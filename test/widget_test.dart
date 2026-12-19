import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/features/common/validation/form_validation_helper.dart';
import 'package:true_travels/owner_module/home/providers/owner_dashboard_provider.dart';
import 'package:true_travels/owner_module/listing/models/owner_listing_preview_data.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/document_preview_dialog.dart';
import 'package:true_travels/owner_module/listing/presentation/owner_listing_preview_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/listing/services/document_picker_service.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/slots/providers/owner_slot_provider.dart';
import 'package:true_travels/owner_module/subscription/providers/owner_subscription_provider.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/contact_details_screen.dart';
import 'package:true_travels/traveller_module/features/booking/providers/booking_provider.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/providers/enquiry_provider.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/profile_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/data/demo_vehicle_data.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/providers/wishlist_provider.dart';
import 'package:true_travels/traveller_module/home_screen/providers/traveller_home_provider.dart';
import 'package:true_travels/traveller_module/home_screen/widgets/curved_bottom_navigation_bar.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/login_screen/otp_verification_screen.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/login_screen/splash_screen.dart';
import 'package:true_travels/main.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/listing/presentation/list_vehicle_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/domain/wishlist_service.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/utils/screen_util.dart';

const String _mockTestToken = 'mock_session_token_001';
const int _mockTestUserId = 9001;

Widget _wrapWithProviders(Widget child) {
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

void main() {
  testWidgets('Splash screen loads and transitions to onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const TrueBusApp());
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets(
    'CurvedBottomNavigationBar renders 4 tabs with assets and responds to tap',
    (WidgetTester tester) async {
      int selectedIndex = 0;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: const SizedBox(),
            bottomNavigationBar: StatefulBuilder(
              builder: (context, setState) {
                return CurvedBottomNavigationBar(
                  currentIndex: selectedIndex,
                  onTap: (index) {
                    setState(() => selectedIndex = index);
                  },
                  tabs: const [
                    CurvedBottomNavTab(
                      label: 'Home',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_home_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_home_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'My Booking',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_calender_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_calender_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'Vehicle',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_van_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_van_icon.png',
                    ),
                    CurvedBottomNavTab(
                      label: 'Profile',
                      inactiveIconAsset: 'Assets/traveller_module/home_assets/main_profile_icon.png',
                      activeIconAsset: 'Assets/traveller_module/home_assets/dark_profile_icon.png',
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(CurvedBottomNavigationBar), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('My Booking'), findsOneWidget);
      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Tap 'My Booking' tab (tab 1)
      await tester.tap(find.byKey(const ValueKey('nav_tab_1')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 1);

      // Tap 'Vehicle' tab (tab 2)
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 2);

      // Tap 'Profile' tab (tab 3)
      await tester.tap(find.byKey(const ValueKey('nav_tab_3')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 3);

      // Tap 'Home' tab (tab 0)
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(selectedIndex, 0);
    },
  );

  testWidgets(
    'MyEnquiryScreen renders header, filter chips, banner card, and enquiry cards',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(home: Scaffold(body: MyEnquiryScreen())),
        ),
      );
      await tester.pumpAndSettle();

      // Verify top bar and header titles
      expect(find.text('My bookings'), findsOneWidget);
      expect(find.text('My Bookings'), findsOneWidget);
      expect(find.text('4 Trips'), findsOneWidget);
      expect(
        find.text('Manage your scheduled & past journeys'),
        findsOneWidget,
      );

      // Verify filter chips exist
      expect(find.byKey(const ValueKey('filter_chip_All')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('filter_chip_Completed')),
        findsOneWidget,
      );

      // Verify default 'All' state displays booking cards
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Tempo Van'), findsOneWidget);

      // Tap 'Upcoming' filter chip
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Upcoming')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Upcoming')));
      await tester.pumpAndSettle();

      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('Tempo Van'), findsNothing);

      // Tap 'Completed' filter chip
      await tester.ensureVisible(
        find.byKey(const ValueKey('filter_chip_Completed')),
      );
      await tester.tap(find.byKey(const ValueKey('filter_chip_Completed')));
      await tester.pumpAndSettle();

      expect(find.text('Tourist Bus'), findsNothing);
      expect(find.text('Tempo Van'), findsOneWidget);

      // Verify concierge help banner
      expect(find.text('Need help with a trip?'), findsOneWidget);
      expect(find.text('24/7 dedicated travel concierge'), findsOneWidget);
      expect(find.text('Chat'), findsOneWidget);

      // Switch back to 'All' filter and tap 'Tourist Bus' to verify navigation to BookingDetailsScreen
      await tester.ensureVisible(find.byKey(const ValueKey('filter_chip_All')));
      await tester.tap(find.byKey(const ValueKey('filter_chip_All')));
      await tester.pumpAndSettle();

      expect(find.text('Tourist Bus'), findsOneWidget);
      await tester.tap(find.text('Tourist Bus'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Details'), findsOneWidget);
      expect(find.text('Booking information'), findsOneWidget);
      expect(find.text('TTB426873'), findsOneWidget);
      expect(find.text('Fare Details'), findsOneWidget);
      expect(find.text('Total Paid'), findsOneWidget);
      expect(find.text('₹ 30,800'), findsOneWidget);
      expect(find.text('Payment Information'), findsOneWidget);
      expect(find.text('UPI786543218'), findsOneWidget);
      expect(find.text('Download Invoice'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleDetailsScreen renders overview, specs, amenities, and book button',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(
            home: VehicleDetailsScreen(
              initialTitle: 'Luxury Tourist Bus',
              initialRating: '4.8',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify AppBar title
      expect(find.text('Vehicle Details'), findsOneWidget);

      // Verify Vehicle Title and Specs
      expect(find.text('Luxury Tourist Bus'), findsOneWidget);
      expect(find.text('49 Seater'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsOneWidget);
      expect(find.text('2023 Model'), findsOneWidget);

      // Verify Book Now button navigates to BookingScreen
      expect(find.text('Book Now'), findsOneWidget);
      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();

      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('Plan your group trip'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleDetailsScreen renders Tempo Traveller details and specs correctly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(
            home: VehicleDetailsScreen(
              initialTitle: 'Tempo Traveller',
              initialImage: 'Assets/traveller_module/home_assets/traveler_example_image_1.png',
              initialRating: '4.7',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify AppBar title
      expect(find.text('Vehicle Details'), findsOneWidget);

      // Verify Tempo Title, Price and Specs
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('Per Day ₹10,500'), findsOneWidget);
      expect(find.text('30 Seater'), findsOneWidget);
      expect(find.text('Tempo'), findsOneWidget);
      expect(find.text('Tempo Information'), findsOneWidget);
      expect(find.text('Temple Tours'), findsOneWidget);
      expect(find.text('Tamil Nadu (All India Valid)'), findsOneWidget);

      // Verify Book Now button navigates to BookingScreen
      expect(find.text('Book Now'), findsOneWidget);
      await tester.tap(find.text('Book Now'));
      await tester.pumpAndSettle();

      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('30 Seater · 1 + 1 Executive'), findsOneWidget);
    },
  );

  testWidgets(
    'VehicleCatalogScreen renders available fleet with vehicles and tags',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const VehicleCatalogScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Vehicle'), findsOneWidget);
      expect(find.text('Available Fleet'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsWidgets);
      expect(find.text('Traveller Van'), findsOneWidget);
      expect(find.text('Audio & Mic System'), findsWidgets);
      expect(find.text('View Details'), findsWidgets);

      // Verify Heart like button toggles wishlist without navigating
      expect(WishlistService.isWishlisted('Traveller Van'), isFalse);
      final heartFinder = find.byType(Consumer<WishlistProvider>);
      expect(heartFinder, findsWidgets);
      await tester.tap(heartFinder.at(1));
      await tester.pumpAndSettle();
      expect(WishlistService.isWishlisted('Traveller Van'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      WishlistService.remove('Traveller Van');

      // Tap anywhere on the vehicle card (e.g. title) -> opens VehicleDetailsScreen once
      await tester.tap(find.text('Traveller Van'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Traveller Van',
      );
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // Tap View Details button -> opens VehicleDetailsScreen once (no duplicate route)
      await tester.tap(find.text('View Details').at(1));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);
    },
  );

  testWidgets(
    'ProfileScreen renders user profile, personal info, account, and support settings',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      UserProfileService.updateProfile(
        name: 'Sanjay Kumar',
        phone: '+91 6385649792',
        location: 'Coimbatore',
        email: 'sanjay@travel.com',
      );

      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const ProfileScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Welcome, Sanjay !'), findsOneWidget);
      expect(find.text('Traveller'), findsOneWidget);
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Personal Information'), findsOneWidget);
      expect(find.text('Sanjay Kumar'), findsOneWidget);
      expect(find.text('+91 6385649792'), findsOneWidget);
      expect(find.text('sanjay@travel.com'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Support & Settings'), findsOneWidget);
      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Help & Support'), findsOneWidget);
      expect(find.text('About True Travel'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
      expect(find.text('Logout'), findsOneWidget);

      // Tap Theme to verify Theme modal with Light and Dark options
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      expect(find.text('Choose Theme'), findsOneWidget);
      expect(find.text('Light Mode'), findsOneWidget);
      expect(find.text('Dark Mode'), findsOneWidget);

      // Tap Dark Mode to switch theme
      await tester.tap(find.text('Dark Mode'));
      await tester.pumpAndSettle();

      // Scroll to Logout and tap it to verify logout confirmation popup appears
      await tester.scrollUntilVisible(find.text('Logout'), 300);
      await tester.tap(find.text('Logout'));
      await tester.pumpAndSettle();

      // Verify Log Out? popup dialog (Frame 2147228964)
      expect(find.text('Log Out?'), findsOneWidget);
      expect(
        find.text('Are you sure you want to log out\nof your account?'),
        findsOneWidget,
      );
      expect(find.text('Cancel'), findsOneWidget);

      // Tap final Logout in confirmation dialog to verify navigation to LoginScreen
      await tester.tap(
        find.descendant(of: find.byType(Dialog), matching: find.text('Logout')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingScreen renders header, progress bar, trip details and save CTA',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const BookingScreen();
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title & Sections
      expect(find.text('Booking'), findsOneWidget);
      expect(find.text('Plan your group trip'), findsOneWidget);
      expect(find.text('Trip details'), findsOneWidget);

      // Verify Trip Types
      expect(find.text('Round trip'), findsOneWidget);
      expect(find.text('One way'), findsOneWidget);
      expect(find.text('Local trip'), findsOneWidget);

      // Initial mode is 'Round trip' -> includes 'Return date'
      expect(find.textContaining('Return date'), findsOneWidget);

      // Switch to 'One way' -> no 'Return date', has 'Pickup time'
      await tester.tap(find.text('One way'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Return date'), findsNothing);
      expect(find.textContaining('Pickup time'), findsOneWidget);

      // Switch to 'Local trip' -> has 'Start time' and 'End time'
      await tester.tap(find.text('Local trip'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Start time'), findsOneWidget);
      expect(find.textContaining('End time'), findsOneWidget);
      expect(find.textContaining('Return date'), findsNothing);

      // Switch back to 'Round trip'
      await tester.tap(find.text('Round trip'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Return date'), findsOneWidget);

      // Verify Map action and CTA
      expect(find.text('View Map'), findsOneWidget);
      expect(find.text('Save and Next'), findsOneWidget);

      // Tap 'Save and Next' with empty mandatory fields -> blocked, mandatory fields red, optional fields normal
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsNothing);
      final pickupContainer = tester.widget<Container>(
        find.byKey(const ValueKey('booking_pickup_container')),
      );
      expect(
        ((pickupContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );
      final purposeContainer = tester.widget<Container>(
        find.byKey(const ValueKey('booking_trip_purpose_container')),
      );
      expect(
        ((purposeContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        const Color(0xFFE2E8F0),
      );

      // Type pickup & destination -> red border remains until Save and Next is clicked again
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.pumpAndSettle();
      final pickupWhileTyping = tester.widget<Container>(
        find.byKey(const ValueKey('booking_pickup_container')),
      );
      expect(
        ((pickupWhileTyping.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );

      // Fill remaining mandatory trip details and re-click Save and Next
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Ooty',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '25',
      );
      final bookingProvider = Provider.of<BookingProvider>(
        tester.element(find.byType(BookingScreen)),
        listen: false,
      );
      bookingProvider.setDepartureDate(DateTime(2026, 12, 25));
      bookingProvider.setReturnDate(DateTime(2026, 12, 27));
      bookingProvider.setPickupTime(const TimeOfDay(hour: 8, minute: 0));
      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsOneWidget);
      expect(
        find.text('ABC Travels will contact you about this trip.'),
        findsOneWidget,
      );
      expect(find.text('Confirm Booking'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);

      // Tap Confirm Booking empty -> blocks and highlights only mandatory contact fields
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Fare & payment'), findsNothing);
      final nameFieldBefore = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_name_input')),
      );
      expect(
        nameFieldBefore.decoration?.enabledBorder?.borderSide.color,
        FormValidationHelper.errorBorderColor,
      );
      final emailFieldBefore = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_email_input')),
      );
      expect(
        emailFieldBefore.decoration?.enabledBorder?.borderSide.color,
        const Color(0xFFE2E8F0),
      );

      // Typing name keeps red border until Confirm Booking is clicked again
      await tester.enterText(
        find.widgetWithText(TextField, 'Enter your name'),
        'Sanjay Kumar',
      );
      await tester.pumpAndSettle();
      final nameFieldWhileTyping = tester.widget<TextField>(
        find.byKey(const ValueKey('contact_name_input')),
      );
      expect(
        nameFieldWhileTyping.decoration?.enabledBorder?.borderSide.color,
        FormValidationHelper.errorBorderColor,
      );

      await tester.enterText(
        find.widgetWithText(TextField, '10-digit mobile number'),
        '9876543210',
      );
      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();

      // Verify Fare & payment screen elements
      expect(find.text('Fare & payment'), findsOneWidget);
      expect(find.text('TRIP FARE (ESTIMATED)'), findsOneWidget);
      expect(find.text('₹28,750'), findsWidgets);
      expect(find.text('Confirm Booking'), findsWidgets);

      // Uncheck Terms & Conditions -> tapping Confirm Booking blocks navigation and highlights checkbox red
      await tester.ensureVisible(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.tap(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();
      expect(find.text('Payment'), findsNothing);
      final termsCheckboxInvalid = tester.widget<Checkbox>(
        find.byKey(const ValueKey('fare_terms_checkbox')),
      );
      expect(
        termsCheckboxInvalid.side?.color,
        FormValidationHelper.errorBorderColor,
      );

      // Re-check Terms & Conditions -> red border persists until Confirm Booking is clicked again
      await tester.tap(find.byKey(const ValueKey('fare_terms_checkbox')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Checkbox>(
              find.byKey(const ValueKey('fare_terms_checkbox')),
            )
            .side
            ?.color,
        FormValidationHelper.errorBorderColor,
      );
      ScaffoldMessenger.of(
        tester.element(find.byKey(const ValueKey('fare_terms_checkbox'))),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Tap final Confirm Booking and verify navigation to Payment Screen
      await tester.tap(find.widgetWithText(ElevatedButton, 'Confirm Booking'));
      await tester.pumpAndSettle();

      expect(find.text('Payment'), findsOneWidget);
      expect(find.text('Amount Payable'), findsOneWidget);

      // Tap a payment method and verify confirmation modal appears
      await tester.tap(find.text('Pay by any UPI App'));
      await tester.pumpAndSettle();

      expect(find.text('Booking Confirmed!'), findsOneWidget);
      expect(find.text('Back to Home'), findsOneWidget);
    },
  );

  testWidgets('WishlistScreen renders header, items and details action', (
    WidgetTester tester,
  ) async {
    WishlistService.toggle(
      const WishlistItem(
        title: 'Luxury Tourist Bus',
        imageAsset:
            'Assets/traveller_module/home_assets/bus_example_image_1.png',
        rating: '4.5',
        subtitle: 'Comfortable group travel for every journey...',
        specs: '49 Seater · 2 + 2 Pushback · AC',
      ),
    );
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapWithProviders(
        MaterialApp(
          home: Builder(
            builder: (context) {
              ScreenUtil.init(context);
              return const WishlistScreen();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My Wishlist'), findsOneWidget);
    expect(find.text('Luxury Tourist Bus'), findsOneWidget);
    expect(find.text('View Details →'), findsOneWidget);
  });

  testWidgets('OtpVerificationScreen renders and focuses on tap', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: const MaterialApp(
          home: Scaffold(
            body: OtpVerificationScreen(phoneNumber: '+91 8888888888'),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('OTP Verification'), findsOneWidget);
    expect(find.text('+91 8888888888'), findsOneWidget);
    expect(find.text('Enter OTP'), findsOneWidget);
    expect(find.text('Verify OTP'), findsOneWidget);

    // Tap OTP field to focus
    await tester.tap(find.text('Enter OTP'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });

  testWidgets('EditProfileScreen renders with centered avatar', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _wrapWithProviders(
        const MaterialApp(
          home: EditProfileScreen(
            phoneNumber: '+91 8888888888',
            isInitialSetup: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Edit Profile'), findsOneWidget);
    expect(find.text('Personal Information'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Maybe Later'), findsOneWidget);

    // Verify when opened from Profile Screen (isInitialSetup: false), Maybe Later is NOT shown
    await tester.pumpWidget(
      _wrapWithProviders(
        const MaterialApp(home: EditProfileScreen(isInitialSetup: false)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Maybe Later'), findsNothing);
  });

  testWidgets(
    'LoginScreen renders phone entry with WhatsApp and SMS channel pills',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');
      ApiWrapper.client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category list',
            'data': [
              {'value': '2', 'name': 'Traveller'},
              {'value': '1', 'name': 'Owner'},
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Enter your mobile number to get started'),
        findsOneWidget,
      );
      expect(find.text('+91'), findsOneWidget);
      expect(find.text('8012312321'), findsOneWidget);
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('SMS'), findsOneWidget);

      // Verify Send OTP triggers error message when empty/invalid
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('enter a valid phone number'), findsOneWidget);

      // Tap SMS channel
      await tester.tap(find.text('SMS'));
      await tester.pumpAndSettle();

      // Tap WhatsApp channel
      await tester.tap(find.text('WhatsApp'));
      await tester.pumpAndSettle();

      // Role selection pills are removed from phone screen
      expect(find.text('Traveller'), findsNothing);
      expect(find.text('Owner'), findsNothing);
      expect(find.text('Send OTP'), findsOneWidget);

      // Developer testing bypass: entering 8888888888 navigates to RoleSelectionScreen
      await tester.enterText(find.byType(TextField), '8888888888');
      await tester.pumpAndSettle();
      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(find.text('Login Successful!'), findsOneWidget);
      expect(find.text('Traveller'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
    },
  );

  testWidgets(
    'RoleSelectionScreen renders Login Successful dialog with tick icon and role selection',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');
      ApiWrapper.client = MockClient((request) async {
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category list',
            'data': [
              {'value': '2', 'name': 'Traveller'},
              {'value': '1', 'name': 'Owner'},
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
          child: const MaterialApp(
            home: RoleSelectionScreen(phoneNumber: '+91 8888888888'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Login Successful!'), findsOneWidget);
      expect(
        find.text('Welcome to TrueBus. One last\nstep — tell us who you are.'),
        findsOneWidget,
      );
      expect(find.text('I am'), findsOneWidget);
      expect(find.text('Traveller'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);

      // Tap Owner card
      await tester.tap(find.text('Owner'));
      await tester.pumpAndSettle();

      // Tap Traveller card
      await tester.tap(find.text('Traveller'));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'HomeScreen filter bottom sheet renders with custom assets and sections',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapWithProviders(const MaterialApp(home: HomeScreen())),
      );
      await tester.pumpAndSettle();

      // Find and tap the filter icon
      final filterIconFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png';
      });
      expect(filterIconFinder, findsOneWidget);
      await tester.tap(filterIconFinder);
      await tester.pumpAndSettle();

      // Verify Bottom Sheet contents
      expect(find.text('Filter Vehicles'), findsOneWidget);
      expect(find.text('Reset All'), findsOneWidget);
      expect(find.text('Vehicle Type'), findsOneWidget);
      expect(find.text('Seating Capacity'), findsOneWidget);
      expect(find.text('Amenities'), findsOneWidget);
      expect(find.text('Fuel Type'), findsOneWidget);

      // Verify chips inside bottom sheet
      final sheetFinder = find.byType(BottomSheet);
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Tourist Bus')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('Tempo Traveller'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('10-20 Seats')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: sheetFinder,
          matching: find.text('Air Conditioned'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Petrol')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: sheetFinder, matching: find.text('Diesel')),
        findsOneWidget,
      );

      // Tap a chip
      await tester.tap(
        find.descendant(of: sheetFinder, matching: find.text('Tourist Bus')),
      );
      await tester.pumpAndSettle();

      // Tap Reset All
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();

      // Find and tap the cross close button
      final closeFinder = find.byWidgetPredicate((widget) {
        return widget is Image &&
            widget.image is AssetImage &&
            (widget.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/cross_icon_3.png';
      });
      expect(closeFinder, findsOneWidget);
      await tester.tap(closeFinder);
      await tester.pumpAndSettle();

      // Verify bottom sheet is dismissed
      expect(find.text('Filter Vehicles'), findsNothing);
    },
  );

  testWidgets(
    'OwnerHomeScreen renders metrics, booking request, upcoming trip, and manage slots',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(const MaterialApp(home: OwnerHomeScreen())),
      );
      await tester.pumpAndSettle();

      // Verify Metrics Grid
      expect(find.text("Today's Earnings"), findsOneWidget);
      expect(find.text('₹24,000'), findsOneWidget);
      expect(find.text('FROM YESTERDAY'), findsOneWidget);
      expect(find.text('This Month'), findsOneWidget);
      expect(find.text('₹96,000'), findsOneWidget);
      expect(find.text('Active Vehicles'), findsOneWidget);
      expect(find.text('Upcoming Trips'), findsOneWidget);

      // Verify Booking Request Card
      expect(find.text('Booking Request'), findsOneWidget);
      expect(find.text('Pending (14:32m)'), findsOneWidget);

      // Verify Upcoming Trip Card
      expect(find.text('Upcoming Trip'), findsOneWidget);
      expect(find.text('CONFIRMED'), findsOneWidget);
      expect(find.text('View Details'), findsNWidgets(2));

      // Verify Manage Slots & Listing Plan
      expect(find.text('Manage slots'), findsOneWidget);
      expect(find.text('You Listing Plan'), findsOneWidget);
      expect(find.text('Active'), findsOneWidget);

      // Verify Floating Action Button and navigation to ListVehicleScreen
      final fabFinder = find.byKey(const ValueKey('owner_home_fab'));
      expect(fabFinder, findsOneWidget);

      await tester.tap(fabFinder);
      await tester.pumpAndSettle();

      expect(find.text('List Vehicles'), findsOneWidget);
      expect(find.text('Next: Services & Photos'), findsOneWidget);

      // Fill mandatory Step 1 fields before advancing to Step 2
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Eicher Skyline',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'tn38ab4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '21',
      );
      await tester.enterText(
        find.byKey(const ValueKey('mfg_year_input')),
        '2024',
      );
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );
      await tester.pumpAndSettle();

      // Select new mandatory Step 1 fields via dropdowns
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('ac_facility_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dual Chiller').last);
      await tester.pumpAndSettle();

      // Tap next to go to Step 2
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();

      expect(find.text('Next: Documents'), findsOneWidget);

      // Tap next to go to Step 3
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();

      expect(find.text('Submit for Review'), findsOneWidget);
      final submitButton = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      expect(submitButton.onPressed, isNull);
    },
  );

  testWidgets(
    'OwnerBookingDetailsScreen renders Android Large - 28 cards and responds to action buttons',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(home: OwnerBookingDetailsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title
      expect(find.text('Bookings'), findsOneWidget);

      // Verify Vehicle & Occupancy Card
      expect(find.text('Tempo Traveller'), findsOneWidget);
      expect(find.text('17 SEATS'), findsOneWidget);
      expect(find.text('17 Seats • AC Pushback Luxury'), findsOneWidget);
      expect(find.text('TN 38 AB 4567'), findsOneWidget);
      expect(find.text('Assigned & Verified'), findsOneWidget);
      expect(find.text('Booked Occupancy'), findsOneWidget);
      expect(find.text('14 / 17 Seats Scanned'), findsOneWidget);

      // Verify Route Blueprint Card
      expect(find.text('ROUTE BLUEPRINT'), findsOneWidget);
      expect(find.text('Hill Sector 4'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('Gandhipuram'), findsOneWidget);
      expect(find.text('Ooty'), findsOneWidget);
      expect(find.text('Charing Cross'), findsOneWidget);
      expect(find.text('86 km'), findsOneWidget);

      // Verify Trip Information Card
      expect(find.text('Trip Information'), findsOneWidget);
      expect(find.text('22 Nov 2026'), findsOneWidget);
      expect(find.text('07:00 AM'), findsNWidgets(2));
      expect(find.text('17 Seats (2+1)'), findsOneWidget);
      expect(find.text('One Way'), findsOneWidget);

      // Verify Traveller Details Card
      expect(find.text('Traveller Details'), findsOneWidget);
      expect(find.text('Rajesh Kumar'), findsOneWidget);

      // Verify Payment Summary Card
      expect(find.text('Payment Summary'), findsOneWidget);
      expect(find.text('✓ Paid in Full'), findsOneWidget);
      expect(find.text('12,500'), findsOneWidget);
      expect(find.text('11,000'), findsOneWidget);
      expect(find.text('1,500'), findsOneWidget);
      expect(find.byIcon(Icons.currency_rupee_rounded), findsNWidgets(3));
      expect(find.text('Download Tax Invoice'), findsOneWidget);

      // Verify Bottom Action Bar
      expect(find.text('✕ Decline'), findsOneWidget);
      expect(find.text('✓ Accept'), findsOneWidget);

      // Tap Accept button - opens Accept bottom sheet
      await tester.tap(find.text('✓ Accept'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Booking Request?'), findsOneWidget);
      expect(find.text('ASSIGNMENT VERIFICATION'), findsOneWidget);
      expect(find.text('17 Seats'), findsOneWidget);
      expect(find.text('S. Murugan'), findsOneWidget);
      expect(find.text('+91 98421 XXXXX'), findsOneWidget);

      final changeButtons = find.widgetWithText(TextButton, 'Change');
      expect(changeButtons, findsNWidgets(2));
      final vehicleChangeRect = tester.getRect(changeButtons.at(0));
      final driverChangeRect = tester.getRect(changeButtons.at(1));
      expect(vehicleChangeRect.top, lessThan(driverChangeRect.top));
      expect(
        (vehicleChangeRect.right - driverChangeRect.right).abs(),
        lessThanOrEqualTo(0.5),
      );
      final vehicleChangeText = tester.widget<Text>(
        find.descendant(
          of: changeButtons.at(0),
          matching: find.text('Change'),
        ),
      );
      expect(vehicleChangeText.style?.color, const Color(0xFF0E7490));
      expect(vehicleChangeText.style?.fontWeight, FontWeight.w600);

      await tester.tap(changeButtons.at(0));
      await tester.tap(changeButtons.at(1));
      await tester.pumpAndSettle();

      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Confirm & Accept'), findsOneWidget);

      // Tap Cancel button - closes sheet
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Booking Request?'), findsNothing);

      // Tap Decline button - opens Decline bottom sheet
      await tester.tap(find.text('✕ Decline'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Booking Request?'), findsOneWidget);
      expect(find.text('Keep Request'), findsOneWidget);
      expect(find.text('Confirm Decline'), findsOneWidget);

      // Tap Keep Request button - closes sheet
      await tester.tap(find.text('Keep Request'));
      await tester.pumpAndSettle();
      expect(find.text('Decline Booking Request?'), findsNothing);
    },
  );

  testWidgets(
    'OwnerSubscriptionScreen renders Figma Android Large - 34 plans correctly',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(const MaterialApp(home: OwnerSubscriptionScreen())),
      );
      await tester.pumpAndSettle();

      expect(find.text('Subscription'), findsOneWidget);
      expect(find.text('Your Current Plan'), findsOneWidget);
      expect(find.text('Choose a Listing Plan'), findsOneWidget);
      expect(find.text('Upgrade anytime'), findsOneWidget);
      expect(find.text('Starter Plan'), findsOneWidget);
      expect(find.text('Growing Fleet'), findsNWidgets(2));
      expect(find.text('Operator Plus'), findsOneWidget);
      expect(find.text('Choose Plan'), findsOneWidget);
      expect(find.text('Current Plan'), findsOneWidget);
      expect(find.text('Upgrade Plan'), findsOneWidget);

      // Scroll to and tap upgrade plan
      await tester.scrollUntilVisible(find.text('Upgrade Plan'), 100);
      await tester.tap(find.text('Upgrade Plan'));
      await tester.pumpAndSettle();
      expect(
        find.text('Successfully switched to Operator Plus!'),
        findsOneWidget,
      );
    },
  );

  test(
    'AuthProvider manages mobile, referral, channel, role, and OTP state',
    () async {
      final auth = AuthProvider();
      addTearDown(auth.dispose);

      expect(auth.mobileNumber, '');
      expect(auth.hasReferralCode, isFalse);
      expect(auth.referralCode, '');
      expect(auth.selectedChannel, OtpChannel.sms);
      expect(auth.selectedRole, UserRole.traveller);
      expect(auth.isLoading, isFalse);
      expect(auth.errorMessage, isNull);
      expect(auth.verificationPhase, VerificationPhase.idle);

      // Invalid phone number sets error message
      final invalidOutcome = await auth.submitMobileNumber('123');
      expect(invalidOutcome, isNull);
      expect(auth.errorMessage, 'enter a valid phone number');

      // Setting mobile number clears previous error message
      auth.setMobileNumber('9876543210');
      expect(auth.mobileNumber, '9876543210');
      expect(auth.formattedPhoneNumber, '+91 9876543210');
      expect(auth.errorMessage, isNull);

      // Referral state toggles and clears when unchecked
      auth.setHasReferralCode(true);
      auth.setReferralCode('TL101935');
      expect(auth.hasReferralCode, isTrue);
      expect(auth.referralCode, 'TL101935');
      auth.setHasReferralCode(false);
      expect(auth.referralCode, '');

      // Channel and role updates
      auth.setSelectedChannel(OtpChannel.whatsapp);
      expect(auth.selectedChannel, OtpChannel.whatsapp);
      auth.setSelectedRole(UserRole.owner);
      expect(auth.selectedRole, UserRole.owner);

      // Auth response mapping
      auth.setAuthResponse({
        'user_id': _mockTestUserId,
        'cid': ApiConfig.cid,
        'f_token': 'sample_token',
        'is_new_user': true,
      });
      expect(auth.userId, '$_mockTestUserId');
      expect(auth.cid, ApiConfig.cid);
      expect(auth.fToken, 'sample_token');
      expect(auth.isNewUser, isTrue);

      // Developer bypass submits cleanly without error
      final bypassOutcome = await auth.submitMobileNumber('8888888888');
      expect(bypassOutcome, 'bypass');
      expect(auth.errorMessage, isNull);
    },
  );

  testWidgets(
    'LoginScreen toggles referral code input field with gift icon and preserves login UI',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(),
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('I have a referral code'), findsOneWidget);
      expect(find.text('Enter referral code'), findsNothing);
      expect(find.byIcon(Icons.card_giftcard_rounded), findsNothing);

      await tester.tap(find.text('I have a referral code'));
      await tester.pumpAndSettle();

      expect(find.text('Enter referral code'), findsOneWidget);
      expect(find.byIcon(Icons.card_giftcard_rounded), findsOneWidget);

      await tester.tap(find.text('I have a referral code'));
      await tester.pumpAndSettle();

      expect(find.text('Enter referral code'), findsNothing);
      expect(find.byIcon(Icons.card_giftcard_rounded), findsNothing);
    },
  );

  testWidgets(
    'LoginScreen submits login API without referral code, stores session, and navigates to OTP',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      Uri? capturedUri;
      String? capturedContentType;
      Map<String, String>? capturedBody;

      ApiWrapper.client = MockClient((request) async {
        capturedUri = request.url;
        capturedContentType = request.headers['Content-Type'];
        capturedBody = request.bodyFields;
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Allow to next page',
            'user_id': _mockTestUserId,
            'cid': ApiConfig.cid,
            'comp_name': 'TRUE TRAVELS',
            'otp': '264915',
            'mobile': '8608205304',
            'device_id': '13',
            'f_token': _mockTestToken,
            'app_signature': 'itufuifyfufu',
            'is_new_user': true,
            'name': '',
            'profile_image': '',
            'cus_type': '',
            'cus_type_name': '',
            'referral_code': 'TB0002',
            'refby_code': '',
            's_type': '1',
            'wa_sent': null,
          }),
          200,
        );
      });

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      final authProvider = AuthProvider();

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).first, '8608205304');
      await tester.pump();
      await tester.tap(find.text('Send OTP'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(capturedUri.toString(), 'https://true-bus.in/ai/api/m_api/');
      expect(
        capturedContentType,
        contains('application/x-www-form-urlencoded'),
      );
      expect(capturedBody, {
        'cid': ApiConfig.cid,
        'mobile': '8608205304',
        's_type': '1',
        'device_id': '13',
        'lt': '11',
        'ln': '11',
        'type': '2500',
        'referral_code': '',
        'app_signature': 'itufuifyfufu',
      });
      expect(capturedBody!.containsKey('country_code'), isFalse);
      expect(capturedBody!.containsKey('request_id'), isFalse);

      expect(find.byType(OtpVerificationScreen), findsOneWidget);
      expect(authProvider.userId, '$_mockTestUserId');
      expect(authProvider.cid, ApiConfig.cid);
      expect(authProvider.fToken, _mockTestToken);
      expect(authProvider.isNewUser, isTrue);
      expect(authProvider.isAuthenticated, isFalse);

      // Secure storage must NOT be populated before Verify OTP succeeds
      final provisionalStored = await AuthStorageService.readVerifiedSession();
      expect(provisionalStored['user_id'], isNull);
      expect(provisionalStored['f_token'], isNull);
    },
  );

  test('AuthProvider sends referral code, surfaces backend errors, and handles invalid HTTP/JSON', () async {
    FlutterSecureStorage.setMockInitialValues({});
    DeviceInfoService.setTestDeviceId('13');
    Map<String, String>? capturedBody;

    ApiWrapper.client = MockClient((request) async {
      capturedBody = request.bodyFields;
      return http.Response(
        jsonEncode({'error': true, 'error_msg': 'Invalid referral code'}),
        200,
      );
    });

    final auth = AuthProvider();
    addTearDown(() {
      auth.dispose();
      ApiWrapper.resetClient();
      DeviceInfoService.setTestDeviceId(null);
    });

    auth.setHasReferralCode(true);
    auth.setReferralCode('TL101935');
    final failedOutcome = await auth.submitMobileNumber('8608205304');

    expect(failedOutcome, isNull);
    expect(capturedBody?['referral_code'], 'TL101935');
    expect(auth.errorMessage, 'Invalid referral code');
    expect(auth.isLoading, isFalse);

    ApiWrapper.client = MockClient((_) async => http.Response('not json', 200));
    final badJsonOutcome = await auth.submitMobileNumber('8608205304');
    expect(badJsonOutcome, isNull);
    expect(
      auth.errorMessage,
      'Invalid response received from server. Please try again.',
    );
    expect(auth.isLoading, isFalse);

    ApiWrapper.client = MockClient((_) async => http.Response('error', 500));
    final serverErrorOutcome = await auth.submitMobileNumber('8608205304');
    expect(serverErrorOutcome, isNull);
    expect(auth.errorMessage, 'Unable to complete login request (HTTP 500).');
    expect(auth.isLoading, isFalse);
  });

  test('AuthProvider.verifyOtp sends type 2501, handles loading/errors, and persists only on success', () async {
    FlutterSecureStorage.setMockInitialValues({});
    DeviceInfoService.setTestDeviceId('13');

    final auth = AuthProvider();
    addTearDown(() {
      auth.dispose();
      ApiWrapper.resetClient();
      DeviceInfoService.setTestDeviceId(null);
    });

    // Simulate provisional Login API response
    ApiWrapper.client = MockClient((request) async {
      return http.Response(
        jsonEncode({
          'error': false,
          'error_msg': 'Allow to next page',
          'user_id': _mockTestUserId,
          'cid': ApiConfig.cid,
          'comp_name': 'TRUE TRAVELS',
          'otp': '264915',
          'mobile': '8608205304',
          'device_id': '13',
          'f_token': _mockTestToken,
          'app_signature': 'itufuifyfufu',
          'is_new_user': true,
        }),
        200,
      );
    });
    expect(await auth.submitMobileNumber('8608205304'), 'otp');

    // Confirm secure storage is empty prior to OTP verification
    final beforeVerify = await AuthStorageService.readVerifiedSession();
    expect(beforeVerify['f_token'], isNull);

    // 1. Test incorrect OTP response (error: true)
    ApiWrapper.client = MockClient((request) async {
      expect(request.bodyFields['type'], '2501');
      return http.Response(
        jsonEncode({'error': true, 'error_msg': 'Invalid OTP entered'}),
        200,
      );
    });
    expect(
      await auth.verifyOtp('+91 8608205304', otpOverride: '000000'),
      isFalse,
    );
    expect(auth.isAuthenticated, isFalse);
    expect(auth.errorMessage, 'Invalid OTP entered');
    final afterFailedVerify = await AuthStorageService.readVerifiedSession();
    expect(afterFailedVerify['f_token'], isNull);

    // 2. Test invalid JSON
    ApiWrapper.client = MockClient((_) async => http.Response('{invalid', 200));
    expect(
      await auth.verifyOtp('+91 8608205304', otpOverride: '264915'),
      isFalse,
    );
    expect(
      auth.errorMessage,
      'Invalid response received from server. Please try again.',
    );
    expect(auth.isLoading, isFalse);

    // 3. Test HTTP failure
    ApiWrapper.client = MockClient((_) async => http.Response('err', 500));
    expect(
      await auth.verifyOtp('+91 8608205304', otpOverride: '264915'),
      isFalse,
    );
    expect(auth.errorMessage, 'Unable to verify OTP request (HTTP 500).');
    expect(auth.isLoading, isFalse);

    // 4. Test Network failure
    ApiWrapper.client = MockClient(
      (_) async => throw const SocketException('No network'),
    );
    expect(
      await auth.verifyOtp('+91 8608205304', otpOverride: '264915'),
      isFalse,
    );
    expect(
      auth.errorMessage,
      'No internet connection. Please check your network and try again.',
    );
    expect(auth.isLoading, isFalse);

    // 5. Test loading state & exact request parameters + successful response persistence
    final responseCompleter = Completer<http.Response>();
    Uri? verifyUri;
    String? verifyContentType;
    Map<String, String>? verifyBody;

    ApiWrapper.client = MockClient((request) async {
      verifyUri = request.url;
      verifyContentType = request.headers['Content-Type'];
      verifyBody = request.bodyFields;
      return responseCompleter.future;
    });

    final verifyFuture = auth.verifyOtp(
      '+91 8608205304',
      otpOverride: '264915',
    );
    await Future<void>.delayed(Duration.zero);
    expect(auth.isLoading, isTrue);

    responseCompleter.complete(
      http.Response(
        jsonEncode({
          'error': false,
          'error_msg': 'OTP verified successfully',
          'user_id': _mockTestUserId,
          'cid': ApiConfig.cid,
          'comp_name': 'TRUE TRAVELS',
          'mobile': '8608205304',
          'name': '',
          'profile_image': '',
          'cus_type': '',
          'cus_type_name': '',
          'referral_code': 'TB0002',
          'f_token': _mockTestToken,
          'welcome_bonus_given': true,
          'welcome_coins': 100,
          'validity_days': 90,
          'coins_balance': 100,
          'expiry_date': '2027-03-14 17:30:02',
          'days_left': 90,
          'coins_expired': false,
        }),
        200,
      ),
    );

    expect(await verifyFuture, isTrue);
    expect(auth.isLoading, isFalse);
    expect(auth.isAuthenticated, isTrue);
    expect(verifyUri.toString(), 'https://true-bus.in/ai/api/m_api/');
    expect(verifyContentType, contains('application/x-www-form-urlencoded'));
    expect(verifyBody, {
      'cid': ApiConfig.cid,
      'mobile': '8608205304',
      'otp': '264915',
      'token': _mockTestToken,
      'device_id': '13',
      'ln': '11',
      'lt': '11',
      'type': '2501',
    });

    expect(auth.verifyOtpResponse?.welcomeBonusGiven, isTrue);
    expect(auth.welcomeCoins, 100);
    expect(auth.coinsBalance, 100);
    expect(auth.validityDays, 90);
    expect(auth.expiryDate, '2027-03-14 17:30:02');
    expect(auth.daysLeft, 90);
    expect(auth.coinsExpired, isFalse);

    final verifiedStored = await AuthStorageService.readVerifiedSession();
    expect(verifiedStored['user_id'], '$_mockTestUserId');
    expect(verifiedStored['cid'], ApiConfig.cid);
    expect(verifiedStored['mobile'], '8608205304');
    expect(verifiedStored['f_token'], _mockTestToken);
    expect(verifiedStored['is_new_user'], 'true');
    expect(verifiedStored.containsKey('otp'), isFalse);
  });

  testWidgets(
    'OtpVerificationScreen stays on screen with backend error on failure and opens RoleSelectionDialog on success',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      final authProvider = AuthProvider();
      authProvider.setAuthResponse({
        'user_id': _mockTestUserId,
        'cid': ApiConfig.cid,
        'f_token': _mockTestToken,
        'is_new_user': true,
        'mobile': '8608205304',
      });

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: const MaterialApp(
            home: OtpVerificationScreen(phoneNumber: '+91 8608205304'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Unsuccessful verification shows backend error and does not navigate
      ApiWrapper.client = MockClient((request) async {
        expect(request.bodyFields['type'], '2501');
        return http.Response(
          jsonEncode({
            'error': true,
            'error_msg': 'Incorrect verification code',
          }),
          200,
        );
      });

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700)); // dispersal
      await tester.pump(
        const Duration(milliseconds: 1200),
      ); // verify + minDelay
      await tester.pump(const Duration(milliseconds: 700)); // reverse dispersal

      expect(find.byType(RoleSelectionDialog), findsNothing);
      expect(find.text('Incorrect verification code'), findsOneWidget);
      expect(authProvider.isAuthenticated, isFalse);

      // Successful verification navigates to RoleSelectionDialog
      ApiWrapper.client = MockClient((request) async {
        expect(request.bodyFields['type'], '2501');
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified successfully',
            'user_id': _mockTestUserId,
            'cid': ApiConfig.cid,
            'comp_name': 'TRUE TRAVELS',
            'mobile': '8608205304',
            'f_token': _mockTestToken,
            'welcome_bonus_given': true,
            'welcome_coins': 100,
            'validity_days': 90,
            'coins_balance': 100,
            'expiry_date': '2027-03-14 17:30:02',
            'days_left': 90,
            'coins_expired': false,
          }),
          200,
        );
      });

      await tester.enterText(find.byType(TextField), '264915');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700)); // dispersal
      await tester.pump(
        const Duration(milliseconds: 1200),
      ); // verify + minDelay
      await tester.pump(const Duration(milliseconds: 500)); // converge
      await tester.pump(
        const Duration(milliseconds: 1600),
      ); // success delay -> dialog
      await tester.pump(const Duration(milliseconds: 500)); // dialog entrance

      expect(find.byType(RoleSelectionDialog), findsOneWidget);
      expect(authProvider.isAuthenticated, isTrue);
    },
  );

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
    expect(enquiryProvider.countAll, 4);
    enquiryProvider.setSelectedTab('Completed');
    expect(enquiryProvider.filteredTrips.length, 1);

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
    expect(ownerDashboard.confirmedTripsCount, 4);

    final ownerSubscription = OwnerSubscriptionProvider();
    addTearDown(ownerSubscription.dispose);
    expect(ownerSubscription.switchPlan('Growing Fleet'), isFalse);
    expect(ownerSubscription.switchPlan('Operator Plus'), isTrue);
    expect(ownerSubscription.currentPlan, 'Operator Plus');

    final ownerSlots = OwnerSlotProvider();
    addTearDown(ownerSlots.dispose);
    ownerSlots.setSelectedTab(1);
    final saveMsg = ownerSlots.applyTimeSlotsToDateSlots();
    expect(saveMsg, contains('Slots saved!'));
    expect(ownerSlots.selectedTab, 0);

    final ownerListing = OwnerVehicleListingProvider();
    addTearDown(ownerListing.dispose);
    ownerListing.setCurrentStep(2);
    ownerListing.addServiceDistrict('Madurai');
    expect(ownerListing.currentStep, 2);
    expect(ownerListing.serviceDistricts, contains('Madurai'));
  });

  testWidgets(
    'RoleSelectionScreen loads category list from type 2503 API and updates AuthProvider selection',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      DeviceInfoService.setTestDeviceId('44');
      Map<String, String>? capturedBody;
      Uri? capturedUrl;

      ApiWrapper.client = MockClient((request) async {
        capturedUrl = request.url;
        capturedBody = request.bodyFields;
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category list',
            'data': [
              {'value': '1', 'name': 'Owner'},
              {'value': '2', 'name': 'Customer'},
            ],
          }),
          200,
        );
      });

      final authProvider = AuthProvider();
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: const MaterialApp(
            home: RoleSelectionScreen(phoneNumber: '+91 8888888888'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedUrl?.toString(), 'https://true-bus.in/ai/api/m_api/');
      expect(capturedBody, isNotNull);
      expect(capturedBody!['cid'], ApiConfig.cid);
      expect(capturedBody!['action'], 'list');
      expect(capturedBody!['type'], '2503');
      expect(capturedBody!['ln'], '23');
      expect(capturedBody!['lt'], '32');
      expect(capturedBody!['device_id'], '44');

      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);

      await tester.tap(find.text('Owner'));
      await tester.pumpAndSettle();
      expect(authProvider.selectedRole, UserRole.owner);
      expect(authProvider.selectedCategoryValue, '1');
      expect(authProvider.selectedCategoryName, 'Owner');

      await tester.tap(find.text('Customer'));
      await tester.pumpAndSettle();
      expect(authProvider.selectedRole, UserRole.traveller);
      expect(authProvider.selectedCategoryValue, '2');
      expect(authProvider.selectedCategoryName, 'Customer');
    },
  );

  testWidgets(
    'Persistent auth: SplashScreen navigates directly to HomeScreen for valid Traveller session without showing LoginScreen',
    (WidgetTester tester) async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_cid': ApiConfig.cid,
        'auth_mobile': '8072835244',
        'auth_f_token': 'valid_token_abc',
        'auth_is_new_user': 'false',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
        'auth_user_name': 'Arun Kumar',
        'auth_user_location': 'Chennai',
        'auth_expiry_date': '2099-12-31',
      });
      addTearDown(() {
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(_wrapWithProviders(const MaterialApp(home: SplashScreen())));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(UserProfileService.profile.value.name, 'Arun Kumar');
      expect(UserProfileService.profile.value.phone, '+91 8072835244');
    },
  );

  testWidgets(
    'Persistent auth: SplashScreen navigates directly to OwnerHomeScreen for valid Owner session',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '102',
        'auth_cid': ApiConfig.cid,
        'auth_mobile': '8072835244',
        'auth_f_token': 'owner_token_xyz',
        'auth_is_new_user': 'false',
        'auth_cus_type': '1',
        'auth_cus_type_name': 'Owner',
        'auth_expiry_date': '2099-12-31',
      });
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(_wrapWithProviders(const MaterialApp(home: SplashScreen())));
      await tester.pump();
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerHomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
    },
  );

  test(
    'Persistent auth: logout clears secure storage, expired coin date preserves session, and 401 invalidates session',
    () async {
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_cid': ApiConfig.cid,
        'auth_mobile': '8072835244',
        'auth_f_token': 'valid_token_abc',
        'auth_cus_type': '1',
        'auth_cus_type_name': 'Owner',
        'auth_expiry_date': '2099-12-31',
      });

      final auth = AuthProvider();
      addTearDown(() {
        auth.dispose();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        AuthStorageService.resetStorage();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Valid session restores cleanly
      expect(await auth.restoreSession(), isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.selectedRole, UserRole.owner);

      // 2. Manual logout clears storage and state; reopen cannot restore
      await auth.logout();
      expect(auth.isAuthenticated, isFalse);
      expect(auth.fToken, isNull);
      expect(await auth.restoreSession(), isFalse);

      // 3. Expired welcome-coin date in storage must NOT log out the user
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_mobile': '8072835244',
        'auth_f_token': 'valid_session_token',
        'auth_cus_type': '2',
        'auth_cus_type_name': 'Customer',
        'auth_expiry_date': '2020-01-01',
      });
      expect(await auth.restoreSession(), isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.fToken, 'valid_session_token');
      expect(auth.selectedRole, UserRole.traveller);

      // 4. HTTP 401 unauthorized API response clears active session
      DeviceInfoService.setTestDeviceId('44');
      ApiWrapper.client = MockClient(
        (_) async => http.Response('Unauthorized', 401),
      );
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_mobile': '8072835244',
        'auth_f_token': 'active_token',
      });
      expect(await auth.restoreSession(), isTrue);
      expect(await auth.saveSelectedCategory(), isFalse);
      expect(auth.isAuthenticated, isFalse);
      expect(await auth.restoreSession(), isFalse);
    },
  );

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

      final themeProvider = ThemeProvider(initialMode: ThemeMode.light);
      addTearDown(() async {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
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

  testWidgets(
    'Persistent auth: killing and reopening app after OTP verification restores HomeScreen without OTP',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Step 1: Simulate login + OTP verification in first app instance
      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 77,
              'cid': ApiConfig.cid,
              'mobile': '9876543210',
              'f_token': 'persisted_token_77',
              'is_new_user': false,
              'name': 'Priya Nair',
              'cus_type': '2',
              'cus_type_name': 'Customer',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified',
            'user_id': 77,
            'cid': ApiConfig.cid,
            'mobile': '9876543210',
            'f_token': 'persisted_token_77',
            'name': 'Priya Nair',
            'cus_type': '2',
            'cus_type_name': 'Customer',
            'expiry_date': '2020-01-01', // expired welcome-coin date
            'coins_expired': true,
          }),
          200,
        );
      });

      final firstAuth = AuthProvider();
      addTearDown(firstAuth.dispose);
      expect(await firstAuth.submitMobileNumber('9876543210'), 'otp');
      expect(
        await firstAuth.verifyOtp('+91 9876543210', otpOverride: '123456'),
        isTrue,
      );

      // Simulate app kill by resetting in-memory UserProfileService and creating a fresh widget tree + AuthProvider
      UserProfileService.reset();

      await tester.pumpWidget(
        _wrapWithProviders(const MaterialApp(home: SplashScreen())),
      );
      await tester.pump();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 3500));
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(LoginScreen), findsNothing);
      expect(UserProfileService.profile.value.name, 'Priya Nair');
      expect(UserProfileService.profile.value.phone, '+91 9876543210');
    },
  );

  test(
    'Persistent auth: empty OTP response fields use resolved AuthProvider values and do not overwrite valid stored values',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      final auth = AuthProvider();
      addTearDown(() {
        auth.dispose();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        AuthStorageService.resetStorage();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Login returns full values, Verify OTP omits user_id/mobile/f_token/cus_type
      ApiWrapper.client = MockClient((request) async {
        if (request.bodyFields['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 88,
              'cid': ApiConfig.cid,
              'mobile': '9123456789',
              'f_token': 'login_resolved_token_88',
              'is_new_user': false,
              'name': 'Karthik',
              'cus_type': '1',
              'cus_type_name': 'Owner',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified',
          }),
          200,
        );
      });

      expect(await auth.submitMobileNumber('9123456789'), 'otp');
      expect(
        await auth.verifyOtp('+91 9123456789', otpOverride: '654321'),
        isTrue,
      );

      final stored = await AuthStorageService.readVerifiedSession();
      expect(stored['user_id'], '88');
      expect(stored['cid'], ApiConfig.cid);
      expect(stored['mobile'], '9123456789');
      expect(stored['f_token'], 'login_resolved_token_88');
      expect(stored['cus_type'], '1');
      expect(stored['cus_type_name'], 'Owner');
      expect(stored['name'], 'Karthik');

      // Calling saveVerifiedSession with empty fields must not overwrite valid values
      await AuthStorageService.saveVerifiedSession(
        VerifyOtpResponseModel.fromJson(const {'error': false}),
        isNewUser: false,
      );
      final afterEmptySave = await AuthStorageService.readVerifiedSession();
      expect(afterEmptySave['user_id'], '88');
      expect(afterEmptySave['mobile'], '9123456789');
      expect(afterEmptySave['f_token'], 'login_resolved_token_88');
      expect(afterEmptySave['cus_type'], '1');
      expect(afterEmptySave['cus_type_name'], 'Owner');
    },
  );

  test(
    'Persistent auth: missing or corrupted secure storage is handled safely',
    () async {
      final auth = AuthProvider();
      addTearDown(() {
        auth.dispose();
        AuthStorageService.resetStorage();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Storage throws PlatformException (e.g., corrupted keystore)
      AuthStorageService.setStorage(const _ThrowingSecureStorage());
      expect(await auth.restoreSession(), isFalse);
      expect(auth.isAuthenticated, isFalse);

      // 2. Storage has corrupted non-digit mobile and empty user_id
      AuthStorageService.resetStorage();
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '',
        'auth_mobile': 'corrupted@@@',
        'auth_f_token': 'some_token',
      });
      expect(await auth.restoreSession(), isFalse);
      expect(auth.isAuthenticated, isFalse);

      // 3. Storage is missing f_token
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_mobile': '8072835244',
        'auth_f_token': '',
      });
      expect(await auth.restoreSession(), isFalse);
      expect(auth.isAuthenticated, isFalse);
    },
  );

  testWidgets(
    'Returning Owner persists category across logout and routes directly to OwnerHomeScreen after OTP without RoleSelectionDialog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Mock backend that does NOT echo cus_type on re-login (verifies local account persistence fallback)
      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        final action = request.bodyFields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 201,
              'cid': ApiConfig.cid,
              'mobile': request.bodyFields['mobile'],
              'f_token': 'owner_tok_201',
              'is_new_user': true,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OTP verified',
              'user_id': 201,
              'cid': ApiConfig.cid,
              'mobile': request.bodyFields['mobile'],
              'f_token': 'owner_tok_201',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          return http.Response(
            jsonEncode({'error': false, 'error_msg': 'Saved'}),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. First-time login -> select Owner -> save category -> logout
      final firstAuth = AuthProvider();
      addTearDown(firstAuth.dispose);
      expect(await firstAuth.submitMobileNumber('9876500001'), 'otp');
      expect(
        await firstAuth.verifyOtp('+91 9876500001', otpOverride: '123456'),
        isTrue,
      );
      expect(firstAuth.hasSavedCategory, isFalse);

      firstAuth.setSelectedRole(UserRole.owner);
      expect(await firstAuth.saveSelectedCategory(), isTrue);

      await firstAuth.logout();
      expect(firstAuth.isAuthenticated, isFalse);
      expect(firstAuth.fToken, isNull);
      expect(await firstAuth.restoreSession(), isFalse);

      // 2. Re-login with same mobile -> verify OTP -> should route straight to OwnerHomeScreen
      final reloginAuth = AuthProvider();
      addTearDown(reloginAuth.dispose);
      expect(await reloginAuth.submitMobileNumber('9876500001'), 'otp');

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: reloginAuth,
            child: const MaterialApp(
              home: OtpVerificationScreen(phoneNumber: '+91 9876500001'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700)); // dispersal
      await tester.pump(const Duration(milliseconds: 1200)); // verify + minDelay
      await tester.pump(const Duration(milliseconds: 500)); // converge
      await tester.pump(const Duration(milliseconds: 1500)); // success delay -> navigate
      await tester.pumpAndSettle();

      expect(reloginAuth.hasSavedCategory, isTrue);
      expect(reloginAuth.selectedRole, UserRole.owner);
      expect(find.byType(RoleSelectionDialog), findsNothing);
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Returning Customer persists category across logout and routes directly to HomeScreen after OTP without RoleSelectionDialog',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        final action = request.bodyFields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 202,
              'cid': ApiConfig.cid,
              'mobile': request.bodyFields['mobile'],
              'f_token': 'cust_tok_202',
              'is_new_user': false,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OTP verified',
              'user_id': 202,
              'cid': ApiConfig.cid,
              'mobile': request.bodyFields['mobile'],
              'f_token': 'cust_tok_202',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          return http.Response(
            jsonEncode({'error': false, 'error_msg': 'Saved'}),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. Save Customer category, then explicit logout
      final firstAuth = AuthProvider();
      addTearDown(firstAuth.dispose);
      expect(await firstAuth.submitMobileNumber('9876500002'), 'otp');
      expect(
        await firstAuth.verifyOtp('+91 9876500002', otpOverride: '123456'),
        isTrue,
      );
      firstAuth.setSelectedRole(UserRole.traveller);
      expect(await firstAuth.saveSelectedCategory(), isTrue);
      await firstAuth.logout();
      expect(await firstAuth.restoreSession(), isFalse);

      // 2. Re-login with same mobile -> verify OTP -> should route straight to HomeScreen
      final reloginAuth = AuthProvider();
      addTearDown(reloginAuth.dispose);
      expect(await reloginAuth.submitMobileNumber('9876500002'), 'otp');

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: reloginAuth,
            child: const MaterialApp(
              home: OtpVerificationScreen(phoneNumber: '+91 9876500002'),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 1200));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 1500));
      await tester.pumpAndSettle();

      expect(reloginAuth.hasSavedCategory, isTrue);
      expect(reloginAuth.selectedRole, UserRole.traveller);
      expect(find.byType(RoleSelectionDialog), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  test(
    'Account isolation & category validation: different mobile never reuses previous category, failed save does not persist, backend conflict wins, invalid category handled safely',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      bool failCategorySave = false;
      String? backendCusType;
      String? backendCusTypeName;

      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        final action = request.bodyFields['action'];
        final mobile = request.bodyFields['mobile'];
        final uid = mobile == '9876500010' ? 301 : 302;
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OK',
              'user_id': uid,
              'cid': ApiConfig.cid,
              'mobile': mobile,
              'f_token': 'tok_$uid',
              'is_new_user': false,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OTP verified',
              'user_id': uid,
              'cid': ApiConfig.cid,
              'mobile': mobile,
              'f_token': 'tok_$uid',
              'cus_type': ?backendCusType,
              'cus_type_name': ?backendCusTypeName,
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          if (failCategorySave) {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Save failed'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({'error': false, 'error_msg': 'Saved'}),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. User A logs in, fails category save -> must NOT persist category
      final authA = AuthProvider();
      addTearDown(authA.dispose);
      failCategorySave = true;
      expect(await authA.submitMobileNumber('9876500010'), 'otp');
      expect(await authA.verifyOtp('9876500010', otpOverride: '123456'), isTrue);
      authA.setSelectedRole(UserRole.owner);
      expect(await authA.saveSelectedCategory(), isFalse);
      await authA.logout();

      final authARetry = AuthProvider();
      addTearDown(authARetry.dispose);
      expect(await authARetry.submitMobileNumber('9876500010'), 'otp');
      expect(
        await authARetry.verifyOtp('9876500010', otpOverride: '123456'),
        isTrue,
      );
      expect(authARetry.hasSavedCategory, isFalse);

      // 2. User A succeeds saving Owner -> logs out
      failCategorySave = false;
      authARetry.setSelectedRole(UserRole.owner);
      expect(await authARetry.saveSelectedCategory(), isTrue);
      await authARetry.logout();

      // 3. Different mobile (User B) logs in -> must NOT get User A's Owner category
      final authB = AuthProvider();
      addTearDown(authB.dispose);
      expect(await authB.submitMobileNumber('9876500020'), 'otp');
      expect(await authB.verifyOtp('9876500020', otpOverride: '123456'), isTrue);
      expect(authB.hasSavedCategory, isFalse);
      await authB.logout();

      // 4. Backend returns invalid category ('invalid_cat') -> safely ignored (hasSavedCategory == false)
      backendCusType = 'invalid_cat';
      backendCusTypeName = '';
      final authBInvalid = AuthProvider();
      addTearDown(authBInvalid.dispose);
      expect(await authBInvalid.submitMobileNumber('9876500020'), 'otp');
      expect(
        await authBInvalid.verifyOtp('9876500020', otpOverride: '123456'),
        isTrue,
      );
      expect(authBInvalid.hasSavedCategory, isFalse);
      await authBInvalid.logout();

      // 5. Backend conflicts with local cache for User A (backend says Customer '2', local had Owner '1') -> backend wins & updates local
      backendCusType = '2';
      backendCusTypeName = 'Customer';
      final authAConflict = AuthProvider();
      addTearDown(authAConflict.dispose);
      expect(await authAConflict.submitMobileNumber('9876500010'), 'otp');
      expect(
        await authAConflict.verifyOtp('9876500010', otpOverride: '123456'),
        isTrue,
      );
      expect(authAConflict.hasSavedCategory, isTrue);
      expect(authAConflict.selectedRole, UserRole.traveller);
      expect(authAConflict.selectedCategoryValue, '2');
      final synced = await AuthStorageService.readSavedCategoryForAccount(
        mobile: '9876500010',
        userId: '301',
      );
      expect(synced?['cus_type'], '2');
      expect(synced?['cus_type_name'], 'Customer');
    },
  );

  test(
    'Returning user edge cases: non-2 Customer ID with save cat/cat_name, switching two accounts, changed user_id, and corrupted/unknown categories',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      int userAId = 401;
      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        final action = request.bodyFields['action'];
        final mobile = request.bodyFields['mobile'];
        final uid = mobile == '9876500030' ? userAId : 402;
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OK',
              'user_id': uid,
              'cid': ApiConfig.cid,
              'mobile': mobile,
              'f_token': 'tok_$uid',
              'is_new_user': false,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OTP verified',
              'user_id': uid,
              'cid': ApiConfig.cid,
              'mobile': mobile,
              'f_token': 'tok_$uid',
              'cus_type': '',
              'cus_type_name': '',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          final cat = request.bodyFields['cat'] ?? '';
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Saved',
              'cat': cat,
              'cat_name': cat == '1' ? 'Owner' : 'Customer',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. Account A selects Customer with non-2 ID ('3') -> save API returns cat='3', cat_name='Customer'
      final authA = AuthProvider();
      addTearDown(authA.dispose);
      expect(await authA.submitMobileNumber('9876500030'), 'otp');
      expect(await authA.verifyOtp('9876500030', otpOverride: '123456'), isTrue);
      authA.selectCategory(const CategoryItem(value: '3', name: 'Customer'));
      expect(await authA.saveSelectedCategory(), isTrue);
      expect(authA.selectedCategoryValue, '3');
      expect(authA.selectedCategoryName, 'Customer');
      await authA.logout();

      // 2. Account B saves Owner ('1') -> logs out
      final authB = AuthProvider();
      addTearDown(authB.dispose);
      expect(await authB.submitMobileNumber('9876500040'), 'otp');
      expect(await authB.verifyOtp('9876500040', otpOverride: '123456'), isTrue);
      authB.selectCategory(const CategoryItem(value: '1', name: 'Owner'));
      expect(await authB.saveSelectedCategory(), isTrue);
      await authB.logout();

      // 3. Account A logs back in EVEN WITH A CHANGED backend user_id (401 -> 999)
      userAId = 999;
      final authAReturn = AuthProvider();
      addTearDown(authAReturn.dispose);
      expect(await authAReturn.submitMobileNumber('9876500030'), 'otp');
      expect(
        await authAReturn.verifyOtp('9876500030', otpOverride: '123456'),
        isTrue,
      );
      expect(authAReturn.hasSavedCategory, isTrue);
      expect(authAReturn.selectedRole, UserRole.traveller);
      expect(authAReturn.selectedCategoryValue, '3');
      expect(authAReturn.selectedCategoryName, 'Customer');
      await authAReturn.logout();

      // 4. Account B logs back in -> still Owner ('1'), never contaminated by Account A
      final authBReturn = AuthProvider();
      addTearDown(authBReturn.dispose);
      expect(await authBReturn.submitMobileNumber('9876500040'), 'otp');
      expect(
        await authBReturn.verifyOtp('9876500040', otpOverride: '123456'),
        isTrue,
      );
      expect(authBReturn.hasSavedCategory, isTrue);
      expect(authBReturn.selectedRole, UserRole.owner);
      expect(authBReturn.selectedCategoryValue, '1');
      await authBReturn.logout();

      // 5. Unknown/corrupted category values are rejected and NEVER auto-mapped to Customer
      expect(
        AuthStorageService.normalizeValidCategory(
          cusType: '99',
          cusTypeName: 'UnknownRole',
        ),
        isNull,
      );
      expect(
        AuthStorageService.normalizeValidCategory(
          cusType: '0',
          cusTypeName: '',
        ),
        isNull,
      );

      FlutterSecureStorage.setMockInitialValues({
        'auth_account_category_mobile_9876500050': '{corrupted_json',
      });
      expect(
        await AuthStorageService.readSavedCategoryForAccount(
          mobile: '9876500050',
        ),
        isNull,
      );

      FlutterSecureStorage.setMockInitialValues({
        'auth_account_category_mobile_9876500050': jsonEncode({
          'cus_type': '99',
          'cus_type_name': 'UnknownRole',
          'mobile': '9876500050',
        }),
      });
      expect(
        await AuthStorageService.readSavedCategoryForAccount(
          mobile: '9876500050',
        ),
        isNull,
      );
    },
  );

  testWidgets(
    'RoleSelectionScreen shows loading state, error with retry/deliberate fallback, and supports >2 categories',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      DeviceInfoService.setTestDeviceId('44');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      // 1. Loading state followed by error -> error banner & Retry shown (NOT silent fallback)
      final loadingCompleter = Completer<http.Response>();
      int callCount = 0;
      ApiWrapper.client = MockClient((request) async {
        callCount++;
        if (callCount == 1) {
          return loadingCompleter.future;
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category list',
            'data': [
              {'value': '1', 'name': 'Owner'},
              {'value': '2', 'name': 'Customer'},
              {'value': '3', 'name': 'Agent'},
            ],
          }),
          200,
        );
      });

      final authProvider = AuthProvider();
      addTearDown(authProvider.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider,
          child: const MaterialApp(
            home: RoleSelectionScreen(phoneNumber: '+91 9876500060'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Loading roles...'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Traveller'), findsNothing);

      // Complete first call with error
      loadingCompleter.complete(
        http.Response(
          jsonEncode({'error': true, 'error_msg': 'Failed to fetch roles'}),
          200,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Failed to fetch roles'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('Use Default'), findsOneWidget);
      expect(find.text('Traveller'), findsNothing);

      // 2. Tap Retry -> calls Category List API again and renders 3 dynamic categories
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(callCount, 2);
      expect(find.text('Owner'), findsOneWidget);
      expect(find.text('Customer'), findsOneWidget);
      expect(find.text('Agent'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);

      // 3. Deliberate fallback flow when a fresh screen encounters an error and user taps "Use Default"
      ApiWrapper.client = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': true, 'error_msg': 'Service unavailable'}),
          200,
        ),
      );
      final authFallback = AuthProvider();
      addTearDown(authFallback.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: authFallback,
          child: MaterialApp(
            key: UniqueKey(),
            home: const RoleSelectionScreen(phoneNumber: '+91 9876500061'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Service unavailable'), findsOneWidget);
      await tester.tap(find.text('Use Default'));
      await tester.pumpAndSettle();

      expect(find.text('Traveller'), findsOneWidget);
      expect(find.text('Owner'), findsOneWidget);
      expect(authFallback.selectedCategoryValue, '2');
    },
  );

  testWidgets(
    'EditProfileScreen initial setup: Done saves category (blocks navigation on error & retries), Maybe Later saves category, and Back returns to RoleSelectionScreen without saving',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      bool failSave = true;
      int saveCallCount = 0;

      ApiWrapper.client = MockClient((request) async {
        final type = request.bodyFields['type'];
        final action = request.bodyFields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 501,
              'cid': ApiConfig.cid,
              'mobile': '9876500070',
              'f_token': 'valid_save_tok_501',
              'is_new_user': true,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 501,
              'cid': ApiConfig.cid,
              'mobile': '9876500070',
              'f_token': 'valid_save_tok_501',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'list') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': [
                {'value': '1', 'name': 'Owner'},
                {'value': '2', 'name': 'Customer'},
              ],
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          saveCallCount++;
          if (failSave) {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Category save rejected'}),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Saved',
              'cat': request.bodyFields['cat'],
              'cat_name': request.bodyFields['cat'] == '1' ? 'Owner' : 'Customer',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. Back button on initial setup returns to RoleSelectionScreen WITHOUT calling saveCategory
      final authBack = AuthProvider();
      addTearDown(authBack.dispose);
      expect(await authBack.submitMobileNumber('9876500070'), 'otp');
      expect(await authBack.verifyOtp('9876500070', otpOverride: '123456'), isTrue);
      authBack.selectCategory(const CategoryItem(value: '2', name: 'Customer'));

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: authBack,
            child: const MaterialApp(
              home: EditProfileScreen(
                phoneNumber: '+91 9876500070',
                isInitialSetup: true,
                isOwner: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      expect(saveCallCount, 0);
      expect(find.byType(RoleSelectionScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      // 2. Done: fails first (stays on EditProfileScreen with SnackBar), retries & succeeds -> HomeScreen
      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: authBack,
            child: MaterialApp(
              key: UniqueKey(),
              home: const EditProfileScreen(
                phoneNumber: '+91 9876500070',
                isInitialSetup: true,
                isOwner: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(0), 'Anitha Devi');
      await tester.enterText(find.byType(TextField).at(2), 'Madurai');
      await tester.pump();

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(saveCallCount, 1);
      expect(find.text('Category save rejected'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);

      failSave = false;
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(saveCallCount, 2);
      expect(find.byType(HomeScreen), findsOneWidget);
      final savedCustomer = await AuthStorageService.readSavedCategoryForAccount(
        mobile: '9876500070',
        userId: '501',
      );
      expect(savedCustomer?['cus_type'], '2');

      // 3. Maybe Later: fails if save API fails, succeeds & enters OwnerHomeScreen when save succeeds
      final authMaybeLater = AuthProvider();
      addTearDown(authMaybeLater.dispose);
      expect(await authMaybeLater.submitMobileNumber('9876500070'), 'otp');
      expect(
        await authMaybeLater.verifyOtp('9876500070', otpOverride: '123456'),
        isTrue,
      );
      authMaybeLater.selectCategory(const CategoryItem(value: '1', name: 'Owner'));

      failSave = true;
      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: authMaybeLater,
            child: MaterialApp(
              key: UniqueKey(),
              home: const EditProfileScreen(
                phoneNumber: '+91 9876500070',
                isInitialSetup: true,
                isOwner: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Maybe Later'));
      await tester.tap(find.text('Maybe Later'));
      await tester.pumpAndSettle();

      expect(saveCallCount, 3);
      expect(find.text('Category save rejected'), findsOneWidget);
      expect(find.byType(OwnerHomeScreen), findsNothing);

      failSave = false;
      await tester.tap(find.text('Maybe Later'));
      await tester.pumpAndSettle();

      expect(saveCallCount, 4);
      expect(find.byType(OwnerHomeScreen), findsOneWidget);
    },
  );

  test(
    'AuthProvider.saveSelectedCategory validates verified mobile and token before calling API',
    () async {
      int apiCalls = 0;
      ApiWrapper.client = MockClient((_) async {
        apiCalls++;
        return http.Response(jsonEncode({'error': false}), 200);
      });
      addTearDown(() {
        ApiWrapper.resetClient();
      });

      final auth = AuthProvider();
      addTearDown(auth.dispose);

      // Missing mobile -> rejected locally without HTTP call
      expect(await auth.saveSelectedCategory(), isFalse);
      expect(apiCalls, 0);
      expect(auth.categoryErrorMessage, contains('mobile'));

      // Valid mobile but missing token -> rejected locally without HTTP call
      expect(
        await auth.saveSelectedCategory(fallbackPhone: '+91 9876500080'),
        isFalse,
      );
      expect(apiCalls, 0);
      expect(auth.categoryErrorMessage, contains('token'));
    },
  );

  testWidgets(
    'EditProfileScreen has no inner TextField borders when focused or unfocused while keeping outer container border',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: ThemeMode.light,
            home: const EditProfileScreen(
              phoneNumber: '+91 9876500090',
              isInitialSetup: false,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields, hasLength(4));

      for (final field in textFields) {
        final dec = field.decoration!;
        expect(dec.filled, isFalse);
        expect(dec.border, InputBorder.none);
        expect(dec.enabledBorder, InputBorder.none);
        expect(dec.focusedBorder, InputBorder.none);
        expect(dec.disabledBorder, InputBorder.none);
        expect(dec.errorBorder, InputBorder.none);
        expect(dec.focusedErrorBorder, InputBorder.none);
      }

      // Verify outer rounded Container border remains intact for each TextField
      final outerContainers = tester.widgetList<Container>(
        find.byWidgetPredicate((widget) {
          if (widget is! Container || widget.decoration is! BoxDecoration) {
            return false;
          }
          final box = widget.decoration! as BoxDecoration;
          final border = box.border;
          return border is Border &&
              border.top.color == const Color(0xFFE2E8F0) &&
              border.top.width == 1.2 &&
              box.borderRadius != null;
        }),
      );
      expect(outerContainers, hasLength(4));

      // Verify unfocused InputDecorator inherits no enabled/focused border
      for (int i = 0; i < 4; i++) {
        final decorator = tester.widget<InputDecorator>(
          find.descendant(
            of: find.byType(TextField).at(i),
            matching: find.byType(InputDecorator),
          ),
        );
        expect(decorator.isFocused, isFalse);
        expect(decorator.decoration.border, InputBorder.none);
        expect(decorator.decoration.enabledBorder, InputBorder.none);
        expect(decorator.decoration.focusedBorder, InputBorder.none);
      }

      // Focus and enter text in Full Name (index 0), Location (index 2), Email (index 3)
      await tester.tap(find.byType(TextField).at(0));
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: find.byType(TextField).at(0),
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(find.byType(TextField).at(0), 'Karthik Raja');
      expect(find.text('Karthik Raja'), findsOneWidget);

      await tester.tap(find.byType(TextField).at(2));
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: find.byType(TextField).at(2),
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(find.byType(TextField).at(2), 'Chennai');
      expect(find.text('Chennai'), findsOneWidget);

      await tester.ensureVisible(find.byType(TextField).at(3));
      await tester.tap(find.byType(TextField).at(3));
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: find.byType(TextField).at(3),
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(find.byType(TextField).at(3), 'karthik@example.com');
      expect(find.text('karthik@example.com'), findsOneWidget);

      // Mobile Number (index 1) remains readOnly with initial digits
      expect(textFields[1].readOnly, isTrue);
      expect(textFields[1].controller?.text, '9876500090');
    },
  );

  testWidgets(
    'App-wide container-wrapped TextFields (LoginScreen, HomeScreen, BookingScreen) have no inner borders when focused or unfocused while preserving standalone themed borders',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      void expectBorderlessDecorator(Finder textFieldFinder, {bool? isFocused}) {
        final dec = tester.widget<InputDecorator>(
          find.descendant(
            of: textFieldFinder,
            matching: find.byType(InputDecorator),
          ),
        );
        if (isFocused != null) {
          expect(dec.isFocused, isFocused);
        }
        expect(dec.decoration.filled, isFalse);
        expect(dec.decoration.border, InputBorder.none);
        expect(dec.decoration.enabledBorder, InputBorder.none);
        expect(dec.decoration.focusedBorder, InputBorder.none);
        expect(dec.decoration.disabledBorder, InputBorder.none);
        expect(dec.decoration.errorBorder, InputBorder.none);
        expect(dec.decoration.focusedErrorBorder, InputBorder.none);
      }

      // 1. LoginScreen: Mobile Number & Referral Code fields
      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('I have a referral code'));
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNWidgets(2));
      expectBorderlessDecorator(find.byType(TextField).at(0), isFocused: false);
      expectBorderlessDecorator(find.byType(TextField).at(1), isFocused: false);

      await tester.tap(find.byType(TextField).at(0));
      await tester.pump();
      expectBorderlessDecorator(find.byType(TextField).at(0), isFocused: true);
      await tester.enterText(find.byType(TextField).at(0), '98765');
      expect(find.text('98765'), findsOneWidget);

      await tester.tap(find.byType(TextField).at(1));
      await tester.pump();
      expectBorderlessDecorator(find.byType(TextField).at(1), isFocused: true);
      await tester.enterText(find.byType(TextField).at(1), 'REF50');
      expect(find.text('REF50'), findsOneWidget);

      // 2. Customer HomeScreen: Search field
      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byType(TextField).first;
      expectBorderlessDecorator(searchField, isFocused: false);
      await tester.tap(searchField);
      await tester.pump();
      expectBorderlessDecorator(searchField, isFocused: true);
      await tester.enterText(searchField, 'Sleeper Bus');
      expect(find.text('Sleeper Bus'), findsOneWidget);

      // Outer search Container border remains preserved
      expect(
        find.ancestor(
          of: searchField,
          matching: find.byWidgetPredicate((widget) {
            if (widget is! Container || widget.decoration is! BoxDecoration) {
              return false;
            }
            final border = (widget.decoration! as BoxDecoration).border;
            return border is Border &&
                border.top.color == const Color(0xFF7A869A) &&
                border.top.width == 1.0;
          }),
        ),
        findsOneWidget,
      );

      // 3. BookingScreen: Pickup, Destination, Passengers, Requirements
      await tester.pumpWidget(
        _wrapWithProviders(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const BookingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bookingFields = find.byType(TextField);
      expect(bookingFields, findsNWidgets(4));
      for (int i = 0; i < 4; i++) {
        expectBorderlessDecorator(bookingFields.at(i), isFocused: false);
      }
      await tester.ensureVisible(bookingFields.at(0));
      await tester.tap(bookingFields.at(0));
      await tester.pump();
      expectBorderlessDecorator(bookingFields.at(0), isFocused: true);
      await tester.enterText(bookingFields.at(0), 'Coimbatore');
      expect(find.text('Coimbatore'), findsOneWidget);

      // 4. Standalone TextField without outer Container keeps themed OutlineInputBorder
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: TextField(
                decoration: InputDecoration(labelText: 'Make & Model Name'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final inputTheme = AppTheme.lightTheme.inputDecorationTheme;
      expect(inputTheme.enabledBorder, isA<OutlineInputBorder>());
      expect(
        (inputTheme.enabledBorder! as OutlineInputBorder).borderSide.color,
        AppTheme.lightOutline,
      );
      expect(inputTheme.focusedBorder, isA<OutlineInputBorder>());
      expect(
        (inputTheme.focusedBorder! as OutlineInputBorder).borderSide.color,
        AppTheme.primaryCyan,
      );
      expect(
        (inputTheme.focusedBorder! as OutlineInputBorder).borderSide.width,
        1.5,
      );
      final standaloneDecorator = tester.widget<InputDecorator>(
        find.byType(InputDecorator),
      );
      expect(standaloneDecorator.decoration.border, isA<OutlineInputBorder>());
      expect(
        standaloneDecorator.decoration.enabledBorder,
        isA<OutlineInputBorder>(),
      );
      expect(
        standaloneDecorator.decoration.focusedBorder,
        isA<OutlineInputBorder>(),
      );
      await tester.tap(find.byType(TextField));
      await tester.pump();
      expect(
        tester.widget<InputDecorator>(find.byType(InputDecorator)).isFocused,
        isTrue,
      );
    },
  );

  testWidgets(
    'Customer HomeScreen: Where To Go See More opens Vehicle tab and entire vehicle card opens VehicleDetailsScreen without breaking favourite or scroll',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
      final wishlistProvider = WishlistProvider();
      addTearDown(homeProvider.dispose);
      addTearDown(wishlistProvider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<TravellerHomeProvider>.value(
                value: homeProvider,
              ),
              ChangeNotifierProvider<WishlistProvider>.value(
                value: wishlistProvider,
              ),
            ],
            child: MaterialApp(
              key: UniqueKey(),
              theme: AppTheme.lightTheme,
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap arrow icon inside "Where To Go" -> "See More" area
      final whereToGoHeaderRow = find.ancestor(
        of: find.text('Where To Go'),
        matching: find.byType(Row),
      ).first;
      await tester.ensureVisible(whereToGoHeaderRow);
      await tester.pumpAndSettle();

      final seeMoreArrow = find.descendant(
        of: whereToGoHeaderRow,
        matching: find.byIcon(Icons.arrow_forward_rounded),
      );
      await tester.tap(seeMoreArrow);
      await tester.pumpAndSettle();

      expect(homeProvider.currentNavIndex, 2);
      final bottomBar = tester.widget<CurvedBottomNavigationBar>(
        find.byType(CurvedBottomNavigationBar),
      );
      expect(bottomBar.currentIndex, 2);

      // Return to Home tab and also verify tapping 'See More' text navigates to Vehicle tab
      homeProvider.switchToHome();
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: whereToGoHeaderRow,
          matching: find.text('See More'),
        ),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);

      // Return to Home tab to test vehicle cards
      homeProvider.switchToHome();
      await tester.pumpAndSettle();

      // 2. Tap favourite icon -> toggles Wishlist ONLY (no navigation)
      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      final favButton = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/hear_icon_2.png',
      );
      await tester.ensureVisible(favButton.first);
      await tester.pumpAndSettle();
      await tester.tap(favButton.first);
      await tester.pump();
      expect(wishlistProvider.items.length, 1);
      expect(find.byType(VehicleDetailsScreen), findsNothing);
      await tester.tap(find.byIcon(Icons.favorite_rounded).first);
      await tester.pump();
      expect(wishlistProvider.items.length, 0);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 3. Tap vehicle card title -> opens VehicleDetailsScreen once with correct vehicle data
      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Luxury Tourist Bus',
      );
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 4. Tap Verified badge -> opens VehicleDetailsScreen
      await tester.ensureVisible(find.text('Verified').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verified').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 5. Tap View Details button -> single navigation (no duplicate route push)
      await tester.ensureVisible(find.text('View Details').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('View Details').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(
        tester.element(find.byType(VehicleDetailsScreen)),
      ).pop();
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // 6. Horizontal scroll still works and tapping second card passes Tempo Traveller data
      final horizontalCarousel = find.ancestor(
        of: find.text('Luxury Tourist Bus').first,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is SingleChildScrollView &&
              widget.scrollDirection == Axis.horizontal,
        ),
      );
      await tester.ensureVisible(horizontalCarousel.first);
      await tester.pumpAndSettle();
      await tester.drag(horizontalCarousel.first, const Offset(-180, 0));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Tempo Traveller').first);
      await tester.tap(find.text('Tempo Traveller').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<VehicleDetailsScreen>(find.byType(VehicleDetailsScreen))
            .initialTitle,
        'Tempo Traveller',
      );
    },
  );

  test(
    'Dynamic session credentials: API requests use active user session cid/user_id/token, isolate accounts across logout/login, and reject missing credentials safely',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final List<Map<String, String>> capturedRequests = [];
      String activeCid = '99112233';
      int activeUserId = 701;
      String activeToken = 'tok_user_701';

      ApiWrapper.client = MockClient((request) async {
        final fields = Map<String, String>.from(request.bodyFields);
        capturedRequests.add(fields);
        final type = fields['type'];
        final action = fields['action'];

        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': activeUserId,
              'cid': activeCid,
              'mobile': fields['mobile'],
              'f_token': activeToken,
              'is_new_user': true,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'OTP verified',
              'user_id': activeUserId,
              'cid': activeCid,
              'mobile': fields['mobile'],
              'f_token': activeToken,
            }),
            200,
          );
        }
        if (type == '2503' && action == 'list') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': [
                {'value': '1', 'name': 'Owner'},
                {'value': '2', 'name': 'Customer'},
              ],
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Saved',
              'cat': fields['cat'],
              'cat_name': fields['cat'] == '1' ? 'Owner' : 'Customer',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      // 1. User 1 logs in -> receives session cid '99112233', user_id 701, token 'tok_user_701'
      final auth1 = AuthProvider();
      addTearDown(auth1.dispose);
      expect(await auth1.submitMobileNumber('9876511111'), 'otp');
      expect(capturedRequests.last['cid'], ApiConfig.cid);
      expect(await auth1.verifyOtp('9876511111', otpOverride: '123456'), isTrue);
      expect(capturedRequests.last['cid'], '99112233');
      expect(capturedRequests.last['token'], 'tok_user_701');

      await auth1.fetchRoleCategories(forceRefresh: true);
      expect(capturedRequests.last['action'], 'list');
      expect(capturedRequests.last['cid'], '99112233');

      auth1.selectCategory(const CategoryItem(value: '1', name: 'Owner'));
      expect(await auth1.saveSelectedCategory(), isTrue);
      expect(capturedRequests.last['action'], 'save');
      expect(capturedRequests.last['cid'], '99112233');
      expect(capturedRequests.last['token'], 'tok_user_701');
      expect(capturedRequests.last['mobile'], '9876511111');

      // Fresh provider restores User 1's dynamic cid, user_id, and f_token from secure storage
      final restoredAuth = AuthProvider();
      addTearDown(restoredAuth.dispose);
      expect(await restoredAuth.restoreSession(), isTrue);
      expect(restoredAuth.userId, '701');
      expect(restoredAuth.cid, '99112233');
      expect(restoredAuth.fToken, 'tok_user_701');

      // 2. Logout clears all active session credentials and refuses further API requests
      await restoredAuth.logout();
      expect(restoredAuth.userId, isNull);
      expect(restoredAuth.cid, isNull);
      expect(restoredAuth.fToken, isNull);
      final countBeforeLoggedOutCalls = capturedRequests.length;
      expect(
        await restoredAuth.saveSelectedCategory(fallbackPhone: '+91 9876511111'),
        isFalse,
      );
      expect(
        await restoredAuth.verifyOtp('9876511111', otpOverride: '123456'),
        isFalse,
      );
      expect(capturedRequests.length, countBeforeLoggedOutCalls);

      // 3. Direct AuthApiService calls reject empty/missing credentials with zero HTTP calls
      await expectLater(
        () => AuthApiService.verifyLoginOtp(
          cid: '',
          mobile: '9876511111',
          enteredOtp: '123456',
          fToken: 'tok_user_701',
        ),
        throwsA(isA<UnauthorizedApiException>()),
      );
      await expectLater(
        () => AuthApiService.verifyLoginOtp(
          cid: '99112233',
          mobile: '9876511111',
          enteredOtp: '123456',
          fToken: '',
        ),
        throwsA(isA<UnauthorizedApiException>()),
      );
      await expectLater(
        () => AuthApiService.fetchCategoryList(cid: ''),
        throwsA(isA<AuthApiException>()),
      );
      await expectLater(
        () => AuthApiService.saveCategory(
          cid: '',
          mobile: '9876511111',
          token: 'tok_user_701',
          categoryId: '1',
        ),
        throwsA(isA<UnauthorizedApiException>()),
      );
      await expectLater(
        () => AuthApiService.saveCategory(
          cid: '99112233',
          mobile: '9876511111',
          token: '',
          categoryId: '1',
        ),
        throwsA(isA<UnauthorizedApiException>()),
      );
      expect(capturedRequests.length, countBeforeLoggedOutCalls);

      // 4. User 2 logs in -> uses only User 2's dynamic credentials, never User 1's
      activeCid = '44556677';
      activeUserId = 802;
      activeToken = 'tok_user_802';

      final auth2 = AuthProvider();
      addTearDown(auth2.dispose);
      expect(await auth2.submitMobileNumber('9876522222'), 'otp');
      expect(await auth2.verifyOtp('9876522222', otpOverride: '654321'), isTrue);
      expect(capturedRequests.last['cid'], '44556677');
      expect(capturedRequests.last['token'], 'tok_user_802');

      await auth2.fetchRoleCategories(forceRefresh: true);
      expect(capturedRequests.last['cid'], '44556677');

      auth2.selectCategory(const CategoryItem(value: '2', name: 'Customer'));
      expect(await auth2.saveSelectedCategory(), isTrue);
      expect(capturedRequests.last['cid'], '44556677');
      expect(capturedRequests.last['token'], 'tok_user_802');
      expect(capturedRequests.last['mobile'], '9876522222');

      final storedUser2 = await AuthStorageService.readVerifiedSession();
      expect(storedUser2['user_id'], '802');
      expect(storedUser2['cid'], '44556677');
      expect(storedUser2['f_token'], 'tok_user_802');
      expect(storedUser2['mobile'], '9876522222');
    },
  );

  test(
    'ApiLogger logs request, pretty JSON success/error responses, chunks large payloads, and masks sensitive values',
    () async {
      DeviceInfoService.setTestDeviceId('44');
      final originalDebugPrint = debugPrint;
      final List<String> logs = [];
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) {
          logs.add(message);
        }
      };

      addTearDown(() {
        debugPrint = originalDebugPrint;
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      // 1. Successful Login API log (pretty JSON + secret masking)
      ApiWrapper.client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Allow to next page',
            'user_id': 91,
            'cid': ApiConfig.cid,
            'otp': '998877',
            'mobile': '9876543210',
            'f_token': 'secret_session_tok_91',
            'email': 'driver@example.com',
            'password': 'my_secret_password',
            'rc_document': 'base64_private_bytes',
            'items': List.generate(
              30,
              (i) => {'id': i, 'label': 'Chunk test item $i'},
            ),
          }),
          200,
        );
      });

      await AuthApiService.loginWithMobile(mobile: '9876543210');

      final joinedSuccessLog = logs.join('\n');
      expect(joinedSuccessLog, contains('[API REQUEST] Login API (type: 2500)'));
      expect(joinedSuccessLog, contains('Method   : POST'));
      expect(joinedSuccessLog, contains('https://true-bus.in/ai/api/m_api/'));
      expect(joinedSuccessLog, contains('[API RESPONSE] Login API (type: 2500)'));
      expect(joinedSuccessLog, contains('Status   : 200 (SUCCESS)'));
      expect(joinedSuccessLog, contains('Chunk test item 29'));
      expect(joinedSuccessLog, isNot(contains('secret_session_tok_91')));
      expect(joinedSuccessLog, contains('Backend OTP : 998877'));
      expect(joinedSuccessLog, contains('"otp": "998877"'));
      expect(joinedSuccessLog, isNot(contains('my_secret_password')));
      expect(joinedSuccessLog, isNot(contains('base64_private_bytes')));
      expect(joinedSuccessLog, isNot(contains('9876543210')));
      expect(joinedSuccessLog, contains('******3210'));
      expect(joinedSuccessLog, isNot(contains('driver@example.com')));
      expect(joinedSuccessLog, contains('d***@example.com'));

      // 2. Failed API response (error: true) & Category Save request token masking
      logs.clear();
      ApiWrapper.client = MockClient((_) async {
        return http.Response(
          jsonEncode({'error': true, 'error_msg': 'Invalid session'}),
          200,
        );
      });

      final failedSave = await AuthApiService.saveCategory(
        cid: ApiConfig.cid,
        mobile: '9876543210',
        token: 'super_secret_token_abc',
        categoryId: '1',
      );
      expect(failedSave.error, isTrue);

      final joinedFailLog = logs.join('\n');
      expect(
        joinedFailLog,
        contains('[API REQUEST] Category Save API (type: 2503, action: save)'),
      );
      expect(joinedFailLog, contains('Status   : 200 (FAILED (error: true))'));
      expect(joinedFailLog, isNot(contains('super_secret_token_abc')));
      expect(joinedFailLog, isNot(contains('9876543210')));

      // 3. Transport exception logs [API ERROR] with API name & endpoint
      logs.clear();
      ApiWrapper.client = MockClient(
        (_) async => throw const SocketException('Network down'),
      );
      await expectLater(
        () => AuthApiService.fetchCategoryList(cid: ApiConfig.cid),
        throwsA(isA<AuthApiException>()),
      );

      final joinedErrorLog = logs.join('\n');
      expect(
        joinedErrorLog,
        contains('[API ERROR] Category List API (type: 2503, action: list)'),
      );
      expect(joinedErrorLog, contains('https://true-bus.in/ai/api/m_api/'));
      expect(joinedErrorLog, contains('Network down'));

      // 4. Direct ApiLogger.sanitize check covers nested structures
      final sanitized = ApiLogger.sanitize({
        'token': 'raw_tok',
        'f_token': 'raw_ftok',
        'otp': '123456',
        'password': 'pw',
        'nested': {'authorization': 'Bearer xyz', 'document_data': 'pdf_bytes'},
      }) as Map<String, dynamic>;
      expect(sanitized['token'], '***');
      expect(sanitized['f_token'], '***');
      expect(sanitized['otp'], '***');
      expect(sanitized['password'], '***');
      expect((sanitized['nested'] as Map)['authorization'], '***');
      expect((sanitized['nested'] as Map)['document_data'], '***');
    },
  );

  test(
    'Temporary OTP debug logging prints entered OTP on type 2501 when enableOtpDebugLogging is true and masks when disabled',
    () async {
      DeviceInfoService.setTestDeviceId('44');
      final originalDebugPrint = debugPrint;
      final originalOtpFlag = ApiConfig.enableOtpDebugLogging;
      final List<String> logs = [];
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) {
          logs.add(message);
        }
      };

      addTearDown(() {
        debugPrint = originalDebugPrint;
        ApiConfig.enableOtpDebugLogging = originalOtpFlag;
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      ApiWrapper.client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified successfully',
            'user_id': _mockTestUserId,
            'cid': ApiConfig.cid,
            'mobile': '9876543210',
            'f_token': 'verified_secret_tok',
          }),
          200,
        );
      });

      // 1. Flag enabled (default): entered OTP appears in Verify OTP (2501) request log; tokens/mobile stay masked
      ApiConfig.enableOtpDebugLogging = true;
      await AuthApiService.verifyLoginOtp(
        cid: ApiConfig.cid,
        mobile: '9876543210',
        enteredOtp: '264915',
        fToken: 'provisional_secret_tok',
      );

      final enabledLog = logs.join('\n');
      expect(enabledLog, contains('[API REQUEST] Verify OTP API (type: 2501)'));
      expect(enabledLog, contains('Entered OTP : 264915'));
      expect(enabledLog, contains('"otp": "264915"'));
      expect(enabledLog, isNot(contains('provisional_secret_tok')));
      expect(enabledLog, isNot(contains('verified_secret_tok')));
      expect(enabledLog, isNot(contains('9876543210')));
      expect(enabledLog, contains('******3210'));

      // 2. Flag disabled on Verify OTP: OTP is masked cleanly in Verify OTP (2501) request log
      logs.clear();
      ApiConfig.enableOtpDebugLogging = false;
      await AuthApiService.verifyLoginOtp(
        cid: ApiConfig.cid,
        mobile: '9876543210',
        enteredOtp: '264915',
        fToken: 'provisional_secret_tok',
      );

      final disabledLog = logs.join('\n');
      expect(disabledLog, isNot(contains('264915')));
      expect(disabledLog, isNot(contains('Entered OTP :')));
      expect(disabledLog, contains('"otp": "***"'));

      // 3. Login API (2500) response: backend OTP visible when flag enabled, masked when disabled or release mode
      logs.clear();
      ApiWrapper.client = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Allow to next page',
            'user_id': 77,
            'cid': ApiConfig.cid,
            'otp': '543210',
            'mobile': '9876543210',
            'f_token': 'login_secret_token_77',
          }),
          200,
        );
      });

      ApiConfig.enableOtpDebugLogging = true;
      await AuthApiService.loginWithMobile(mobile: '9876543210');
      final loginEnabledLog = logs.join('\n');
      expect(loginEnabledLog, contains('[API RESPONSE] Login API (type: 2500)'));
      expect(loginEnabledLog, contains('Backend OTP : 543210'));
      expect(loginEnabledLog, contains('"otp": "543210"'));
      expect(loginEnabledLog, isNot(contains('login_secret_token_77')));
      expect(loginEnabledLog, contains('"f_token": "***"'));
      expect(loginEnabledLog, isNot(contains('9876543210')));
      expect(loginEnabledLog, contains('******3210'));

      // Flag disabled on Login API (2500) response masks backend OTP
      logs.clear();
      ApiConfig.enableOtpDebugLogging = false;
      await AuthApiService.loginWithMobile(mobile: '9876543210');
      final loginDisabledLog = logs.join('\n');
      expect(loginDisabledLog, isNot(contains('543210')));
      expect(loginDisabledLog, isNot(contains('Backend OTP :')));
      expect(loginDisabledLog, contains('"otp": "***"'));

      // Release mode simulation (!kDebugMode) logs nothing and masks OTP in sanitizer
      logs.clear();
      ApiConfig.enableOtpDebugLogging = true;
      ApiLogger.isDebugModeOverride = false;
      addTearDown(() => ApiLogger.isDebugModeOverride = null);
      await AuthApiService.loginWithMobile(mobile: '9876543210');
      expect(logs, isEmpty);
      final releaseSanitized = ApiLogger.sanitize({
        'otp': '543210',
        'f_token': 'login_secret_token_77',
      }, allowOtp: true) as Map<String, dynamic>;
      expect(releaseSanitized['otp'], '***');
      expect(releaseSanitized['f_token'], '***');
      ApiLogger.isDebugModeOverride = null;
    },
  );

  test(
    'ApiConfig provides centralized application CID for login while authenticated calls use dynamic session credentials',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      final List<Map<String, String>> capturedBodies = [];
      ApiWrapper.client = MockClient((request) async {
        capturedBodies.add(Map<String, String>.from(request.bodyFields));
        final type = request.bodyFields['type'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'msg': 'OTP sent',
              'f_token': 'provisional_token_login',
              'cid': ApiConfig.cid,
              'user_id': 9001,
              'mobile': '9876543210',
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'msg': 'Verified',
              'f_token': 'verified_session_token',
              'cid': 'user_session_cid_999',
              'user_id': 9001,
              'mobile': '9876543210',
            }),
            200,
          );
        }
        if (type == '2503' && request.bodyFields['action'] == 'save') {
          return http.Response(
            jsonEncode({
              'error': false,
              'msg': 'Saved',
              'cat': '1',
              'cat_name': 'Owner',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': false}), 200);
      });

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      expect(ApiConfig.cid, '77773333');

      final auth = AuthProvider();
      addTearDown(auth.dispose);

      // 1. Login API (2500) uses centralized application ApiConfig.cid
      final loginResp = await auth.submitMobileNumber('9876543210');
      expect(loginResp, isNotNull);
      expect(capturedBodies.last['type'], '2500');
      expect(capturedBodies.last['cid'], ApiConfig.cid);

      // 2. OTP Verification (2501) stores dynamic session credentials from backend
      final otpResp = await auth.verifyOtp(
        '9876543210',
        otpOverride: '123456',
      );
      expect(otpResp, isTrue);
      expect(await AuthStorageService.getCid(), 'user_session_cid_999');
      expect(await AuthStorageService.getUserId(), '9001');
      expect(await AuthStorageService.getToken(), 'verified_session_token');

      // 3. Authenticated API request uses user's stored session CID and token
      final saveResp = await AuthApiService.saveCategory(categoryId: '1');
      expect(saveResp.error, isFalse);
      expect(capturedBodies.last['type'], '2503');
      expect(capturedBodies.last['action'], 'save');
      expect(capturedBodies.last['cid'], 'user_session_cid_999');
      expect(capturedBodies.last['token'], 'verified_session_token');

      // 4. restoreSession rejects missing token or user ID cleanly
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '$_mockTestUserId',
        'auth_mobile': '9876543210',
      });
      expect(await auth.restoreSession(), isFalse);
      expect(auth.isAuthenticated, isFalse);
    },
  );

  test(
    'Centralized AuthStorageService accessors expose verified cid, user_id, token, mobile, and drive API services dynamically',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Empty storage initially
      expect(await AuthStorageService.getCid(), isNull);
      expect(await AuthStorageService.getUserId(), isNull);
      expect(await AuthStorageService.getToken(), isNull);
      expect(await AuthStorageService.getMobile(), isNull);
      expect(await AuthStorageService.hasValidSession(), isFalse);

      // Login only must NOT write provisional credentials to AuthStorageService
      Map<String, String>? lastBody;
      ApiWrapper.client = MockClient((request) async {
        lastBody = Map<String, String>.from(request.bodyFields);
        final type = lastBody!['type'];
        final action = lastBody!['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 9501,
              'cid': 'mock_dyn_cid_1',
              'mobile': '9876540001',
              'f_token': 'provisional_tok_9501',
              'is_new_user': true,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 9501,
              'cid': 'mock_dyn_cid_1',
              'mobile': '9876540001',
              'f_token': 'verified_tok_9501',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'list') {
          return http.Response(
            jsonEncode({
              'error': false,
              'data': [
                {'value': '1', 'name': 'Owner'},
                {'value': '2', 'name': 'Customer'},
              ],
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          return http.Response(
            jsonEncode({
              'error': false,
              'cat': lastBody!['cat'],
              'cat_name': 'Owner',
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      final auth = AuthProvider();
      addTearDown(auth.dispose);
      expect(await auth.submitMobileNumber('9876540001'), 'otp');
      expect(await AuthStorageService.getCid(), isNull);
      expect(await AuthStorageService.getUserId(), isNull);
      expect(await AuthStorageService.getToken(), isNull);
      expect(await AuthStorageService.hasValidSession(), isFalse);

      // Verify OTP persists verified credentials to AuthStorageService
      expect(await auth.verifyOtp('9876540001', otpOverride: '123456'), isTrue);
      expect(await AuthStorageService.getCid(), 'mock_dyn_cid_1');
      expect(await AuthStorageService.getUserId(), '9501');
      expect(await AuthStorageService.getToken(), 'verified_tok_9501');
      expect(await AuthStorageService.getMobile(), '9876540001');
      expect(await AuthStorageService.hasValidSession(), isTrue);

      // Calling AuthApiService without explicit cid/mobile/token resolves directly from AuthStorageService
      await AuthApiService.fetchCategoryList();
      expect(lastBody?['cid'], 'mock_dyn_cid_1');

      await AuthApiService.saveCategory(categoryId: '1');
      expect(lastBody?['cid'], 'mock_dyn_cid_1');
      expect(lastBody?['token'], 'verified_tok_9501');
      expect(lastBody?['mobile'], '9876540001');

      // Logout clears centralized storage and saveCategory refuses without session
      await auth.logout();
      expect(await AuthStorageService.getCid(), isNull);
      expect(await AuthStorageService.getUserId(), isNull);
      expect(await AuthStorageService.getToken(), isNull);
      expect(await AuthStorageService.hasValidSession(), isFalse);
      await expectLater(
        () => AuthApiService.saveCategory(categoryId: '1'),
        throwsA(isA<UnauthorizedApiException>()),
      );
    },
  );

  test(
    'OwnerVehicleListingProvider validates editable vehicle fields, normalizes values, and builds typed save_details payload without fabricating IDs',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final currentYear = DateTime.now().year;

      // 1. Vehicle Type preset vs manual custom value
      provider.setVehicleType('Traveler');
      expect(provider.isPresetVehicleType, isTrue);
      expect(provider.vehicleTypeError, isNull);

      provider.setVehicleType('Sleeper Coach');
      expect(provider.isPresetVehicleType, isFalse);
      expect(provider.vehicleTypeError, isNull);

      // 2. Seating Capacity positive integer validation
      provider.setSeatingCapacity('17 Seats');
      expect(provider.seatingCapacityInt, 17);
      expect(provider.seatingCapacityError, isNull);

      provider.setSeatingCapacity('28');
      expect(provider.seatingCapacityInt, 28);
      expect(provider.seatingCapacityError, isNull);

      for (final invalidSeats in ['0', '-4', '12.5', 'abc', '']) {
        provider.setSeatingCapacity(invalidSeats);
        expect(provider.seatingCapacityInt, isNull);
        expect(provider.seatingCapacityError, isNotNull);
      }
      provider.setSeatingCapacity('24');

      // 3. Manufacturing Year range (2010..currentYear) validation
      provider.setMfgYear('2010');
      expect(provider.mfgYearInt, 2010);
      expect(provider.mfgYearError, isNull);

      provider.setMfgYear('$currentYear');
      expect(provider.mfgYearInt, currentYear);
      expect(provider.mfgYearError, isNull);

      for (final invalidYear in ['2009', '${currentYear + 1}', '22', '202x', '']) {
        provider.setMfgYear(invalidYear);
        expect(provider.mfgYearInt, isNull);
        expect(provider.mfgYearError, isNotNull);
      }
      provider.setMfgYear('2023');

      // 4. Luggage Space case-insensitive validation and normalization
      provider.setLuggageSpace('YeS');
      expect(provider.normalizedLuggageSpace, 'yes');
      expect(provider.luggageSpaceError, isNull);

      provider.setLuggageSpace('  no  ');
      expect(provider.normalizedLuggageSpace, 'no');
      expect(provider.luggageSpaceError, isNull);

      for (final invalidLuggage in ['maybe', '1', '']) {
        provider.setLuggageSpace(invalidLuggage);
        expect(provider.normalizedLuggageSpace, isNull);
        expect(provider.luggageSpaceError, isNotNull);
      }
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');

      // 5. Payload uses integer types & normalized luggage_space; does not invent vehicle_type_id
      final customPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(customPayload, isNotNull);
      expect(customPayload!['vehicle_type_id'], isNull);
      expect(customPayload['vehicle_name'], 'Force Traveller');
      expect(customPayload['reg_number'], 'TN 38 AB 4567');
      expect(customPayload['seating_capacity'], 24);
      expect(customPayload['seating_capacity'], isA<int>());
      expect(customPayload['mfg_year'], 2023);
      expect(customPayload['mfg_year'], isA<int>());
      expect(customPayload['luggage_space'], 'yes');

      // When backend map is provided for presets, preset ID resolves; custom stays null
      const mockBackendMap = {'Luxury Bus': 1, 'Traveler': 2};
      provider.setVehicleType('Traveler');
      final presetPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Eicher Starline',
        regNumber: 'TN 38 CD 1122',
        vehicleTypeIds: mockBackendMap,
      );
      expect(presetPayload?['vehicle_type_id'], 2);

      provider.setVehicleType('Custom Coach');
      final unmappedPayload = provider.buildSaveDetailsPayload(
        vehicleName: 'Custom Coach',
        regNumber: 'TN 38 CD 1122',
        vehicleTypeIds: mockBackendMap,
      );
      expect(unmappedPayload?['vehicle_type_id'], isNull);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 supports selecting and typing all 4 dropdowns with validation and small-screen responsiveness',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final listingProvider = OwnerVehicleListingProvider();
      addTearDown(listingProvider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: listingProvider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Vehicle Type: select existing preset, then manually type custom value
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Luxury Bus'), findsOneWidget);
      expect(find.text('Traveler'), findsOneWidget);
      expect(find.text('Coach Van'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      expect(listingProvider.vehicleType, 'Traveler');
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_type_input')))
            .controller
            ?.text,
        'Traveler',
      );

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_type_input')),
        'Sleeper Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Force Traveller',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.pumpAndSettle();
      expect(listingProvider.vehicleType, 'Sleeper Coach');

      // 2. Seating Capacity: select option, type valid integer, and test invalid value
      await tester.tap(
        find.byKey(const ValueKey('seating_capacity_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('21 Seats').last);
      await tester.pumpAndSettle();
      expect(listingProvider.seatingCapacityInt, 21);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '0',
      );
      await tester.pumpAndSettle();
      // Validation highlights on Next click only (not while typing)
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(find.text('Enter a positive integer'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '26',
      );
      await tester.pumpAndSettle();
      // Red border/error persists while typing until Next is clicked again
      expect(listingProvider.step1InvalidFields, contains('seating_capacity'));

      // 3. Mfg. Year: select option, test invalid/out-of-range on Next click, then enter valid year
      await tester.tap(find.byKey(const ValueKey('mfg_year_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2024').last);
      await tester.pumpAndSettle();
      expect(listingProvider.mfgYearInt, 2024);

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2009');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, contains('mfg_year'));
      expect(listingProvider.step1InvalidFields, isNot(contains('seating_capacity')));

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2035');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.step1InvalidFields, contains('mfg_year'));

      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2018');
      await tester.pumpAndSettle();
      expect(listingProvider.mfgYearInt, 2018);

      // 4. Luggage Space: select No/Yes, type case-insensitive & invalid values
      await tester.tap(
        find.byKey(const ValueKey('luggage_space_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('No').last);
      await tester.pumpAndSettle();
      expect(listingProvider.normalizedLuggageSpace, 'no');

      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Maybe',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 1);
      expect(listingProvider.step1InvalidFields, contains('luggage_space'));

      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'yEs',
      );
      await tester.pumpAndSettle();
      expect(listingProvider.normalizedLuggageSpace, 'yes');
      // Red border stays until Next is clicked again
      expect(listingProvider.step1InvalidFields, contains('luggage_space'));

      // 5. Simulate soft keyboard open on 360x800 small screen without layout overflow
      tester.view.viewInsets = const FakeViewPadding(bottom: 260);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();

      listingProvider.setFuelType('Diesel');
      listingProvider.setSeatingConfiguration('Seater');
      listingProvider.setSeatingLayout('2+2');
      listingProvider.setAcFacilityType('Single Chiller');
      await tester.pumpAndSettle();

      // Valid values allow advancing to Step 2 and retain final typed payload values
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(listingProvider.currentStep, 2);

      final finalPayload = listingProvider.buildSaveDetailsPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(finalPayload, {
        'vehicle_type_id': null,
        'vehicle_name': 'Force Traveller',
        'reg_number': 'TN 38 AB 4567',
        'seating_capacity': 26,
        'mfg_year': 2018,
        'luggage_space': 'yes',
      });
    },
  );

  testWidgets(
    'ListVehicleScreen Steps 2 & 3 validate mandatory/optional/conditional fields, file format/size, checkbox dependency, and backend error mapping',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // File format & strictly-below-5-MB validation across all 5 document fields
      for (final docKey in ['rc', 'insurance', 'fitness', 'permit', 'puc']) {
        provider.removeUploadedDocument(docKey);
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.exe',
            fileSizeBytes: 1024,
          ),
          isNotNull,
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Exact 5 MB (5 * 1024 * 1024 bytes) must be rejected
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.pdf',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes,
          ),
          contains('5 MB'),
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Above 5 MB must be rejected
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.jpg',
            fileSizeBytes: 6 * 1024 * 1024,
          ),
          contains('5 MB'),
        );
        expect(provider.uploadedDocuments.contains(docKey), isFalse);

        // Strictly below 5 MB (5 MB - 1 byte) must be accepted
        expect(
          provider.validateAndUploadDocument(
            docKey: docKey,
            fileNameOrPath: '$docKey.jpeg',
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes - 1,
          ),
          isNull,
        );
        expect(provider.uploadedDocuments.contains(docKey), isTrue);
      }
      // Keep rc, insurance, and fitness uploaded while testing general backend errors;
      // optional permit/puc remain empty
      provider.removeUploadedDocument('permit');
      provider.removeUploadedDocument('puc');

      // Backend field-specific error mapping + non-arbitrary general error handling
      final fieldMapped = provider.applyBackendValidationErrors(
        {
          'error': true,
          'error_msg': 'Validation failed',
          'errors': {
            'reg_number': 'Registration number is invalid',
            'rc': 'RC certificate must be uploaded',
          },
        },
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(fieldMapped.invalidFields, {'reg_number', 'doc_rc'});
      expect(fieldMapped.message, 'Validation failed');

      provider.setVehicleType('Mini Bus');
      provider.setSeatingCapacity('17 Seats');
      provider.setMfgYear('2022');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Single Chiller');
      provider.clearAllValidationState();
      final unmappedGeneral = provider.applyBackendValidationErrors(
        {
          'error': true,
          'error_msg': 'Service temporarily unavailable',
        },
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(unmappedGeneral.invalidFields, isEmpty);
      expect(unmappedGeneral.message, 'Service temporarily unavailable');
      provider.clearAllValidationState();

      // Step 1 mandatory fields (including Mfg. Year and Luggage Space) block when empty
      provider.setMfgYear('');
      provider.setLuggageSpace('');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {'mfg_year', 'luggage_space'});
      expect(
        provider.buildSaveDetailsPayload(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isNull,
      );

      // Fill Mfg. Year & Luggage Space -> Step 1 passes cleanly
      provider.setMfgYear('2022');
      provider.setLuggageSpace('Yes');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isTrue,
      );
      expect(provider.step1InvalidFields, isEmpty);

      // Step 2: Replacing Exterior with an additional photo still fails (both Exterior & Interior required)
      provider.removePhotoAt(0);
      provider.addPhoto({
        'label': 'Side View',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      // Clear optional Amenities to prove amenities never block Step 2
      for (final amenity in provider.selectedAmenities.toList()) {
        provider.toggleAmenity(amenity);
      }
      provider.setCurrentStep(2);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(
        provider.step2InvalidFields,
        containsAll(['photos', 'service_area', 'trip_types']),
      );

      final photosCard = tester.widget<Container>(
        find.byKey(const ValueKey('vehicle_photos_card')),
      );
      expect(
        ((photosCard.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Adding district back does not clear red border until Next is clicked again
      provider.addServiceDistrict('Chennai');
      await tester.pumpAndSettle();
      expect(provider.step2InvalidFields, contains('service_area'));

      // Restore Exterior photo & trip type (with empty Amenities still) -> Step 3 succeeds
      provider.addPhoto({
        'label': 'Exterior',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.toggleTripType('One Way');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Checkbox initially unchecked -> Submit for Review is disabled & payload null
      expect(provider.confirmedAccuracy, isFalse);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );
      expect(
        provider.buildSubmitReviewPayload(
          vehicleName: 'Force Traveller',
          regNumber: 'TN 38 AB 4567',
        ),
        isNull,
      );

      // Check checkbox -> enabled -> submit without Fitness highlights Fitness Certificate red
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(provider.confirmedAccuracy, isTrue);
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNotNull,
      );

      // Remove Fitness while RC & Insurance uploaded and Permit/PUC empty -> highlights ONLY doc_fitness
      provider.removeUploadedDocument('fitness');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_fitness'});
      final fitnessTile = tester.widget<Container>(
        find.byKey(const ValueKey('doc_fitness_tile')),
      );
      expect(
        ((fitnessTile.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Remove mandatory RC too -> highlights RC and Fitness while leaving optional Permit/PUC unmarked
      provider.removeUploadedDocument('rc');
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_rc', 'doc_fitness'});
      expect(
        provider.step3InvalidFields,
        isNot(contains('doc_permit')),
      );
      expect(
        provider.step3InvalidFields,
        isNot(contains('doc_puc')),
      );

      // Uncheck disables button again
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ElevatedButton>(
              find.byKey(const ValueKey('listing_submit_button')),
            )
            .onPressed,
        isNull,
      );

      // Re-upload RC & upload Fitness (leave optional Permit/PUC empty) + check checkbox -> is_confirmed: 1
      expect(
        provider.validateAndUploadDocument(
          docKey: 'rc',
          fileNameOrPath: 'rc.pdf',
          fileSizeBytes: 1024,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'fitness',
          fileNameOrPath: 'fitness.png',
          fileSizeBytes: 2 * 1024 * 1024,
        ),
        isNull,
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      final submitPayload = provider.buildSubmitReviewPayload(
        vehicleName: 'Force Traveller',
        regNumber: 'TN 38 AB 4567',
      );
      expect(submitPayload?['is_confirmed'], 1);
    },
  );

  testWidgets(
    'ListingWorkspaceScreen and OwnerManageSlotsScreen validate on button click while keeping optional notes non-blocking',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(960, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. ListingWorkspaceScreen: Respond dialog validates empty quote on click only
      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(
            home: ListingWorkspaceScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Respond').first);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('workspace_enquiry_response_input')),
        '',
      );
      await tester.tap(find.text('Send Response'));
      await tester.pumpAndSettle();
      expect(
        find.text('Please enter your quote or availability note.'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('workspace_enquiry_response_input')),
        'Available at Rs 20/km',
      );
      await tester.pumpAndSettle();
      // Validation error stays visible while typing until Send Response clicked again
      expect(
        find.text('Please enter your quote or availability note.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Send Response'));
      await tester.pumpAndSettle();
      expect(find.text('Respond to Traveller'), findsNothing);

      // 2. OwnerManageSlotsScreen: Save Slots rejects endTime <= startTime and allows empty optional Note
      final slotProvider = OwnerSlotProvider();
      addTearDown(slotProvider.dispose);
      slotProvider.setSelectedTab(1);
      slotProvider.setStartTime(const TimeOfDay(hour: 18, minute: 0));
      slotProvider.setEndTime(const TimeOfDay(hour: 10, minute: 0));

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerSlotProvider>.value(
            value: slotProvider,
            child: const MaterialApp(
              home: OwnerManageSlotsScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();

      final endTimeContainer = tester.widget<Container>(
        find.byKey(const ValueKey('slots_end_time_container')),
      );
      expect(
        ((endTimeContainer.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );
      expect(slotProvider.selectedTab, 1);

      // Fix end time -> red border clears when Save Slots is clicked again, with optional note empty
      slotProvider.setEndTime(const TimeOfDay(hour: 21, minute: 0));
      ScaffoldMessenger.of(
        tester.element(find.byType(OwnerManageSlotsScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save Slots'));
      await tester.tap(find.text('Save Slots'));
      await tester.pumpAndSettle();
      expect(slotProvider.selectedTab, 0);
    },
  );

  testWidgets(
    'Exclusion check: LoginScreen and EditProfileScreen retain existing validation and UI behaviour unchanged',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // LoginScreen retains its existing Send OTP disabled state when < 10 digits
      expect(find.text('Send OTP'), findsOneWidget);
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();
      expect(find.text('Enter verification code'), findsNothing);

      // EditProfileScreen retains its existing layout and Done / Maybe Later controls
      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(
            home: EditProfileScreen(isInitialSetup: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingScreen Local trip validates Start/End time range with persistent red border until re-submit',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final provider = BookingProvider();
      addTearDown(provider.dispose);

      // Provider-level checks for missing/invalid/valid Local trip times
      provider.setTripType('Local trip');
      provider.setDepartureDate(DateTime(2026, 12, 25));

      // Missing Start Time
      provider.setEndTime(const TimeOfDay(hour: 14, minute: 0));
      expect(
        provider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '12',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(provider.tripInvalidFields, {'pickup_time'});

      // Missing End Time (fresh provider so endTime is null)
      final missingEndProvider = BookingProvider();
      addTearDown(missingEndProvider.dispose);
      missingEndProvider.setTripType('Local trip');
      missingEndProvider.setDepartureDate(DateTime(2026, 12, 25));
      missingEndProvider.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
      expect(
        missingEndProvider.validateAndSaveTripDetails(
          pickupLocation: 'Coimbatore',
          destinationLocation: 'Ooty',
          passengerCount: '12',
          specialRequirements: '',
        ),
        isFalse,
      );
      expect(missingEndProvider.tripInvalidFields, {'end_time'});

      // Widget-level flow on BookingScreen in Local trip mode
      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return const BookingScreen();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Enter pickup location'),
        'Coimbatore',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Where are you travelling to?'),
        'Ooty',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'e.g. 40'),
        '20',
      );

      // Equal End Time == Start Time -> rejected & highlights booking_end_time_container
      provider.setPickupTime(const TimeOfDay(hour: 9, minute: 0));
      provider.setEndTime(const TimeOfDay(hour: 9, minute: 0));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Save and Next'));
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(find.text('Contact details'), findsNothing);
      expect(provider.tripInvalidFields, {'end_time'});
      final equalEndBox = tester.widget<Container>(
        find.byKey(const ValueKey('booking_end_time_container')),
      );
      expect(
        ((equalEndBox.decoration! as BoxDecoration).border! as Border).top.color,
        FormValidationHelper.errorBorderColor,
      );

      // Earlier End Time < Start Time -> rejected & keeps red border
      provider.setEndTime(const TimeOfDay(hour: 8, minute: 30));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();
      expect(find.text('Contact details'), findsNothing);
      expect(provider.tripInvalidFields, {'end_time'});

      // Correct End Time > Start Time -> red border persists until Save and Next is tapped
      provider.setEndTime(const TimeOfDay(hour: 14, minute: 30));
      await tester.pumpAndSettle();
      final endBoxBeforeResubmit = tester.widget<Container>(
        find.byKey(const ValueKey('booking_end_time_container')),
      );
      expect(
        ((endBoxBeforeResubmit.decoration! as BoxDecoration).border! as Border)
            .top
            .color,
        FormValidationHelper.errorBorderColor,
      );

      ScaffoldMessenger.of(
        tester.element(find.byType(BookingScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save and Next'));
      await tester.pumpAndSettle();

      expect(provider.tripInvalidFields, isEmpty);
      expect(find.text('Contact details'), findsOneWidget);
    },
  );

  testWidgets(
    'ContactDetailsScreen and FormValidationHelper enforce strict Indian mobile prefix (6-9) and 10-digit length',
    (WidgetTester tester) async {
      // Direct validator boundary assertions
      expect(FormValidationHelper.isValidIndianMobile('9876543210'), isTrue);
      expect(FormValidationHelper.isValidIndianMobile('6789012345'), isTrue);
      expect(FormValidationHelper.isValidIndianMobile('0000000000'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('1234567890'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('5678901234'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('987654321'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile('98765432101'), isFalse);
      expect(FormValidationHelper.isValidIndianMobile(''), isFalse);

      // Provider-level checks including 11-digit rejection & optional email preservation
      final bookingProvider = BookingProvider();
      addTearDown(bookingProvider.dispose);
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '98765432101',
        ),
        isFalse,
      );
      expect(bookingProvider.contactInvalidFields, {'contact_phone'});
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '5678901234',
        ),
        isFalse,
      );
      expect(
        bookingProvider.validateAndSaveContact(
          name: 'Sanjay',
          phone: '6789012345',
          email: '',
        ),
        isTrue,
      );

      // Widget-level flow on ContactDetailsScreen
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final uiProvider = BookingProvider();
      addTearDown(uiProvider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<BookingProvider>.value(
            value: uiProvider,
            child: MaterialApp(
              home: Builder(
                builder: (context) {
                  ScreenUtil.init(context);
                  return const ContactDetailsScreen();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('contact_name_input')),
        'Sanjay Kumar',
      );

      for (final invalidPhone in ['0000000000', '1234567890', '5678901234', '987654321', '']) {
        await tester.enterText(
          find.byKey(const ValueKey('contact_phone_input')),
          invalidPhone,
        );
        await tester.tap(find.text('Confirm Booking'));
        await tester.pumpAndSettle();
        expect(find.text('Fare & payment'), findsNothing);
        expect(uiProvider.contactInvalidFields, {'contact_phone'});
        final phoneField = tester.widget<TextField>(
          find.byKey(const ValueKey('contact_phone_input')),
        );
        expect(
          phoneField.decoration?.enabledBorder?.borderSide.color,
          FormValidationHelper.errorBorderColor,
        );
      }

      // Entering valid Indian mobile preserves red border until Confirm Booking is clicked again
      await tester.enterText(
        find.byKey(const ValueKey('contact_phone_input')),
        '6789012345',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('contact_phone_input')),
            )
            .decoration
            ?.enabledBorder
            ?.borderSide
            .color,
        FormValidationHelper.errorBorderColor,
      );

      await tester.tap(find.text('Confirm Booking'));
      await tester.pumpAndSettle();
      expect(uiProvider.contactInvalidFields, isEmpty);
      expect(find.text('Fare & payment'), findsOneWidget);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 3 supports real document picking (camera/gallery/files), validation, state preservation, and in-app image/PDF preview',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Initially NO document is marked uploaded and NO checkmark appears
      expect(provider.uploadedDocuments, isEmpty);
      expect(provider.selectedDocuments, isEmpty);

      // Provider-level format, boundary (< 5 MB vs == 5 MB vs > 5 MB), empty, and unreadable checks
      expect(
        provider.applyPickedDocument(
          'rc',
          const PickedDocumentData.error(
            'Unable to read selected file. Please choose a valid PDF, JPG, or PNG file.',
          ),
        ),
        contains('Unable to read'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'empty.pdf',
            bytes: Uint8List(0),
            fileSizeBytes: 0,
          ),
        ),
        contains('empty'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'exact_5mb.pdf',
            bytes: Uint8List(FormValidationHelper.maxDocumentSizeBytes),
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes,
          ),
        ),
        contains('5 MB'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'over_5mb.jpg',
            bytes: Uint8List(FormValidationHelper.maxDocumentSizeBytes + 1024),
            fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes + 1024,
          ),
        ),
        contains('5 MB'),
      );
      expect(
        provider.applyPickedDocument(
          'rc',
          PickedDocumentData(
            fileName: 'notes.txt',
            bytes: Uint8List.fromList(utf8.encode('plain text')),
            fileSizeBytes: 10,
          ),
        ),
        contains('Invalid file format'),
      );
      // Valid JPG just below 5 MB (5 MB - 1 byte) accepted
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: 'permit_below_5mb.jpg',
          bytes: Uint8List.fromList(<int>[0xFF, 0xD8, 0xFF]),
          fileSizeBytes: FormValidationHelper.maxDocumentSizeBytes - 1,
        ),
        isNull,
      );
      expect(provider.uploadedDocuments.contains('permit'), isTrue);
      provider.removeUploadedDocument('permit');

      final fakePicker = _FakeDocumentPickerService();
      provider.setCurrentStep(3);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // All 5 tiles initially display Upload buttons and zero green checkmarks
      for (final docKey in ['rc', 'insurance', 'fitness', 'permit', 'puc']) {
        expect(
          find.byKey(ValueKey('doc_${docKey}_upload_button')),
          findsOneWidget,
        );
        expect(
          find.byKey(ValueKey('doc_${docKey}_checkmark')),
          findsNothing,
        );
      }

      // 1. User cancellation from Camera leaves RC unuploaded without error
      fakePicker.nextCameraResult = null;
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      expect(find.text('Take Photo'), findsOneWidget);
      expect(find.text('Choose from Gallery'), findsOneWidget);
      expect(find.text('Browse Files'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('rc'), isFalse);
      expect(find.byKey(const ValueKey('doc_rc_checkmark')), findsNothing);

      // 2. Take Photo (Camera) with valid PNG uploads RC & reveals checkmark + eye icon
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_camera.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('rc'), isTrue);
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_camera.png');
      expect(find.byKey(const ValueKey('doc_rc_checkmark')), findsOneWidget);
      expect(find.byKey(const ValueKey('doc_rc_view_button')), findsOneWidget);

      // 3. Invalid replacement on RC does NOT overwrite previously valid RC document
      fakePicker.nextFileResult = PickedDocumentData(
        fileName: 'bad_rc.exe',
        bytes: Uint8List.fromList([1, 2, 3]),
        fileSizeBytes: 3,
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_checkmark')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_files')));
      await tester.pumpAndSettle();
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_camera.png');
      expect(find.textContaining('Invalid file format'), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // 4. Browse Files with valid PDF uploads Insurance Certificate
      final samplePdfBytes = Uint8List.fromList(
        utf8.encode('%PDF-1.4\n1 0 obj\n<<>>\nendobj\ntrailer\n<<>>\n%%EOF'),
      );
      fakePicker.nextFileResult = PickedDocumentData(
        fileName: 'insurance_policy.pdf',
        bytes: samplePdfBytes,
        fileSizeBytes: samplePdfBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_files')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('insurance'), isTrue);
      expect(
        provider.getSelectedDocument('insurance')?.fileName,
        'insurance_policy.pdf',
      );
      expect(
        find.byKey(const ValueKey('doc_insurance_checkmark')),
        findsOneWidget,
      );

      // 5. Choose from Gallery uploads Fitness Certificate
      fakePicker.nextGalleryResult = PickedDocumentData(
        fileName: 'fitness_gallery.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_fitness_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_fitness_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_gallery')));
      await tester.pumpAndSettle();
      expect(provider.uploadedDocuments.contains('fitness'), isTrue);
      expect(
        provider.getSelectedDocument('fitness')?.fileName,
        'fitness_gallery.png',
      );

      // 6. Optional Permit & PUC remain optional -> mandatory check passes without them
      expect(provider.computeStep3InvalidFields(), isEmpty);

      // 7. Tap Eye icon on RC (PNG) -> opens in-app image preview with correct document & closes
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('document_image_interactive_viewer')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('document_preview_title')))
            .data,
        'Registration Certificate (RC)',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('rc_camera.png'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );

      // 8. Tap Eye icon on Insurance (PDF) -> opens in-app PDF viewer with correct document & closes
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_insurance_view_button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(
        find.byKey(const ValueKey('document_pdf_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('document_pdf_viewer')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('document_preview_title')))
            .data,
        'Insurance Certificate',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('insurance_policy.pdf'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_pdf_preview_dialog')),
        findsNothing,
      );

      // 9. Each of the 5 document keys maintains its own independent selected file
      expect(
        provider.validateAndUploadDocument(
          docKey: 'permit',
          fileNameOrPath: 'permit.pdf',
          bytes: samplePdfBytes,
          fileSizeBytes: samplePdfBytes.length,
        ),
        isNull,
      );
      expect(
        provider.validateAndUploadDocument(
          docKey: 'puc',
          fileNameOrPath: 'puc.png',
          bytes: _kValidPngBytes,
          fileSizeBytes: _kValidPngBytes.length,
        ),
        isNull,
      );
      expect(provider.selectedDocuments.keys.toSet(), {
        'rc',
        'insurance',
        'fitness',
        'permit',
        'puc',
      });

      // 10. Empty/unreadable document preview handles missing bytes/path safely
      expect(provider.getSelectedDocument('nonexistent'), isNull);
      final dialogFuture = showInAppDocumentPreviewDialog(
        tester.element(find.byType(ListVehicleScreen)),
        docTitle: 'Unreadable Document',
        document: const VehicleDocumentFile(
          docKey: 'permit',
          fileName: 'missing.png',
          extension: 'png',
          fileSizeBytes: 128,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        find.textContaining('unavailable or unreadable'),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();
      await dialogFuture;
    },
  );

  testWidgets(
    'ListVehicleScreen supports backward navigation (2->1, 3->2, 3->1) via Back and tappable completed stepper steps while preserving all data, previews, and forward validation',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = _FakeDocumentPickerService();

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Future incomplete steps cannot be skipped from Step 1
      await tester.tap(find.byKey(const ValueKey('stepper_step_2')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      await tester.tap(find.byKey(const ValueKey('stepper_label_3')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Populate custom Step 1 fields and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 XY 9988',
      );
      provider.setSeatingCapacity('32 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('No');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Future Step 3 cannot be skipped from Step 2
      await tester.tap(find.byKey(const ValueKey('stepper_step_3')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 selections (photo, amenity, district, trip type)
      provider.addPhoto({
        'label': 'Side View',
        'path': 'Assets/traveller_module/home_assets/tembo_image_1.png',
      });
      provider.toggleAmenity('Wi-Fi');
      provider.addServiceDistrict('Madurai');
      provider.toggleTripType('Local Trip');
      await tester.pumpAndSettle();

      // Step 2 -> Step 1 via bottom < Back button (allowed even if Step 2 were incomplete)
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Verify all Step 1 values remained populated
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'BharatBenz Glider',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 09 XY 9988',
      );
      expect(provider.vehicleType, 'Mini Bus');
      expect(provider.seatingCapacity, '32 Seats');
      expect(provider.mfgYear, '2024');
      expect(provider.luggageSpace, 'No');

      // Advance forward Step 1 -> Step 2 -> Step 3
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Verify Step 2 data was preserved after returning to Step 1
      expect(provider.photos.length, 3);
      expect(provider.selectedAmenities, contains('Wi-Fi'));
      expect(provider.serviceDistricts, contains('Madurai'));
      expect(provider.selectedTripTypes, contains('Local Trip'));

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload real documents on Step 3 & toggle confirmation checkbox
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_nav_test.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      fakePicker.nextGalleryResult = PickedDocumentData(
        fileName: 'ins_nav_test.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_gallery')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_confirm_checkbox')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_confirm_checkbox')));
      await tester.pumpAndSettle();
      expect(provider.confirmedAccuracy, isTrue);

      // Step 3 -> Step 2 via bottom < Back button (allowed even though Fitness is still missing)
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step3_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step3_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 -> Step 1 via tappable completed Step 1 label in progress indicator
      await tester.tap(find.byKey(const ValueKey('stepper_label_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Return forward to Step 3 cleanly and test direct Step 3 -> Step 1 via completed Step 1 circle
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Step 3 -> Step 1 directly by tapping completed Step 1 circle
      await tester.tap(find.byKey(const ValueKey('stepper_step_1')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Re-validate on forward navigation: clearing Vehicle Name blocks advancing
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        '',
      );
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, {'vehicle_name'});

      // Restore Vehicle Name & move forward to Step 2, then test Step 3 -> Step 2 via completed Step 2 circle
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.tap(find.byKey(const ValueKey('stepper_step_2')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Return to Step 3 and verify previously uploaded RC & Insurance & checkbox state are intact and previewable
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);
      expect(provider.uploadedDocuments, {'rc', 'insurance'});
      expect(provider.confirmedAccuracy, isTrue);

      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('document_preview_subtitle')),
            )
            .data,
        contains('rc_nav_test.png'),
      );
      await tester.tap(
        find.byKey(const ValueKey('document_preview_close_button')),
      );
      await tester.pumpAndSettle();

      // Submission validation still blocks while Fitness is missing
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_submit_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_submit_button')));
      await tester.pumpAndSettle();
      expect(provider.step3InvalidFields, {'doc_fitness'});
    },
  );

  testWidgets(
    'ListVehicleScreen handles Android system Back and AppBar Back across modals, preview dialog, Steps 3->2->1, and exit to previous screen while preserving data',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = _FakeDocumentPickerService();

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListVehicleScreen(
                              documentPickerService: fakePicker,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Listing'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Listing'));
      await tester.pumpAndSettle();
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.currentStep, 1);

      // Fill Step 1 and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Ashok Leyland Oyster',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 45 CD 1122',
      );
      provider.setSeatingCapacity('21 Seats');
      provider.setMfgYear('2023');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+1');
      provider.setAcFacilityType('Single Chiller');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 state and advance to Step 3
      provider.addServiceDistrict('Trichy');
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload RC document on Step 3
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_sys_back.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // 1. Upload bottom sheet open -> System Back dismisses bottom sheet FIRST (stays on Step 3)
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 2. Document preview dialog open -> System Back closes preview FIRST (stays on Step 3)
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 3. System Back on Step 3 -> Step 2 (never exits screen)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.serviceDistricts, contains('Trichy'));

      // 4. System Back on Step 2 -> Step 1 (never exits screen)
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'Ashok Leyland Oyster',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 45 CD 1122',
      );
      expect(provider.uploadedDocuments, {'rc'});
      expect(provider.getSelectedDocument('rc')?.fileName, 'rc_sys_back.png');

      // 5. Verify AppBar Back arrow steps back 3->2->1 without duplicate navigation
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.tap(find.byKey(const ValueKey('listing_appbar_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // 6. System Back on Step 1 -> exits back to previous screen ('Open Listing')
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('List Vehicles'), findsNothing);
      expect(find.text('Open Listing'), findsOneWidget);
    },
  );

  testWidgets(
    'ListVehicleScreen handles Android edge-swipe predictive Back gestures (3->2->1->previous), modal/preview dismissal, cancel, and preserves data',
    (WidgetTester tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        debugDefaultTargetPlatformOverride = null;
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      const MethodCodec codec = StandardMethodCodec();
      Future<void> dispatchBackGesture(String method, [Object? args]) async {
        final ByteData data = codec.encodeMethodCall(MethodCall(method, args));
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          SystemChannels.backGesture.name,
          data,
          (ByteData? reply) {},
        );
      }

      Future<void> performEdgeSwipeBack({bool commit = true}) async {
        await dispatchBackGesture('startBackGesture', <String, Object?>{
          'touchOffset': <double>[8.0, 400.0],
          'progress': 0.0,
          'swipeEdge': 0,
        });
        await tester.pump();
        await dispatchBackGesture(
          'updateBackGestureProgress',
          <String, Object?>{
            'touchOffset': <double>[140.0, 400.0],
            'progress': 0.5,
            'swipeEdge': 0,
          },
        );
        await tester.pump();
        await dispatchBackGesture(
          commit ? 'commitBackGesture' : 'cancelBackGesture',
        );
        await tester.pumpAndSettle();
      }

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = _FakeDocumentPickerService();

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ListVehicleScreen(
                              documentPickerService: fakePicker,
                            ),
                          ),
                        );
                      },
                      child: const Text('Open Listing'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Listing'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);

      // Fill Step 1 and advance to Step 2
      provider.setVehicleType('Mini Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'BharatBenz Glider',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 09 XY 9876',
      );
      provider.setSeatingCapacity('32 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('CNG');
      provider.setSeatingConfiguration('Semi-Sleeper');
      provider.setSeatingLayout('3+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Modify Step 2 state and advance to Step 3
      provider.addServiceDistrict('Madurai');
      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Upload RC document on Step 3
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'rc_edge_swipe.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // 1. Upload bottom sheet open -> edge-swipe closes sheet first, stays on Step 3
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('doc_insurance_upload_button')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsOneWidget,
      );
      await performEdgeSwipeBack();
      expect(
        find.byKey(const ValueKey('document_upload_options_sheet')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 2. Document preview dialog open -> edge-swipe closes preview first, stays on Step 3
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_view_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_view_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsOneWidget,
      );
      await performEdgeSwipeBack();
      expect(
        find.byKey(const ValueKey('document_image_preview_dialog')),
        findsNothing,
      );
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 3. Cancelled edge-swipe on Step 3 stays on Step 3
      await performEdgeSwipeBack(commit: false);
      expect(provider.currentStep, 3);
      expect(find.text('List Vehicles'), findsOneWidget);

      // 4. Committed edge-swipe on Step 3 -> Step 2 (does NOT exit to Home)
      await performEdgeSwipeBack();
      expect(provider.currentStep, 2);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(provider.serviceDistricts, contains('Madurai'));

      // 5. Committed edge-swipe on Step 2 -> Step 1 (does NOT exit to Home)
      await performEdgeSwipeBack();
      expect(provider.currentStep, 1);
      expect(find.text('List Vehicles'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('vehicle_name_input')))
            .controller
            ?.text,
        'BharatBenz Glider',
      );
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text,
        'TN 09 XY 9876',
      );
      expect(provider.uploadedDocuments, {'rc'});
      expect(
        provider.getSelectedDocument('rc')?.fileName,
        'rc_edge_swipe.png',
      );

      // 6. Committed edge-swipe on Step 1 -> exits listing route to previous screen
      await performEdgeSwipeBack();
      expect(find.text('List Vehicles'), findsNothing);
      expect(find.text('Open Listing'), findsOneWidget);
    },
  );

  testWidgets(
    'Owner Preview Listing opens from Step 3 with unchecked box, shows actual Owner data & documents read-only, and preserves Step 3 state on Back',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      final fakePicker = _FakeDocumentPickerService();

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                documentPickerService: fakePicker,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Step 1 – enter actual vehicle details
      provider.setVehicleType('Luxury Bus');
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo 9600 Coach',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 01 ZZ 7788',
      );
      provider.setSeatingCapacity('45 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      // Step 2 – customize photos, amenities (with sub-amenity under Others), service area, trip types
      final tempDir = Directory.systemTemp.createTempSync('owner_preview_photo_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });
      final additionalPhotoFile = File('${tempDir.path}/side_view.png')
        ..writeAsBytesSync(_kValidPngBytes);
      provider.addPhoto({
        'label': 'Side View',
        'path': additionalPhotoFile.path,
      });
      provider.toggleAmenity('Others');
      provider.toggleAmenity('GPS Tracker');
      provider.addServiceDistrict('Chennai');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Next: Documents'));
      await tester.tap(find.text('Next: Documents'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 3);

      // Step 3 – upload RC document; keep confirmation checkbox UNCHECKED
      fakePicker.nextCameraResult = PickedDocumentData(
        fileName: 'volvo_rc_doc.png',
        bytes: _kValidPngBytes,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('doc_rc_upload_button')),
      );
      await tester.tap(find.byKey(const ValueKey('doc_rc_upload_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('upload_option_camera')));
      await tester.pumpAndSettle();
      ScaffoldMessenger.of(
        tester.element(find.byType(ListVehicleScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      expect(provider.confirmedAccuracy, isFalse);

      // Tap Preview Listing without checking confirmation box
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_preview_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_preview_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsOneWidget);
      expect(find.text('Listing Preview'), findsOneWidget);

      // Actual Step 1 & Step 2 data displayed
      expect(find.text('Volvo 9600 Coach'), findsOneWidget);
      expect(find.text('TN 01 ZZ 7788'), findsNWidgets(2));
      expect(find.text('Luxury Bus'), findsNWidgets(2));
      expect(find.text('45 Seater'), findsOneWidget);
      expect(find.text('2024 Model'), findsOneWidget);
      expect(find.text('Yes'), findsOneWidget);
      expect(find.textContaining('Chennai'), findsWidgets);
      expect(find.text('One Way'), findsOneWidget);
      expect(find.text('Round Trip'), findsOneWidget);
      expect(find.text('Outstation'), findsOneWidget);

      // Photos: Exterior primary + thumbnails (Interior, Side View) switchable on tap
      expect(find.text('Exterior'), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('owner_preview_thumbnail_1')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('owner_preview_thumbnail_1')));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsOneWidget);
      await tester.tap(find.text('Main Image'));
      await tester.pumpAndSettle();
      expect(find.text('Main Image'), findsNothing);

      // Amenities: selected core + GPS Tracker shown, 'Others' suppressed, unselected excluded
      await tester.scrollUntilVisible(
        find.text('GPS Tracker'),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.text('GPS Tracker'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Others'), findsNothing);
      expect(find.text('Wi-Fi'), findsNothing);

      // Documents: RC uploaded filename/status, others Not uploaded, no 'Verified' badge
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('owner_preview_doc_puc')),
        200,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey('owner_preview_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(find.textContaining('volvo_rc_doc.png'), findsOneWidget);
      expect(find.text('Uploaded'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(4));
      expect(find.text('Verified'), findsNothing);

      // Strictly read-only: no customer booking / wishlist / share / enquiry / edit / submit controls
      expect(find.text('Book Now'), findsNothing);
      expect(find.text('Submit for Review'), findsNothing);
      expect(find.text('Upload'), findsNothing);
      expect(find.text('Per Km ₹159'), findsNothing);
      expect(find.text('(1.2k reviews)'), findsNothing);
      expect(find.byIcon(Icons.favorite_rounded), findsNothing);
      expect(find.byIcon(Icons.share_outlined), findsNothing);

      // Return to Step 3 via Preview Back button
      await tester.tap(find.byKey(const ValueKey('owner_preview_back_button')));
      await tester.pumpAndSettle();

      expect(find.byType(OwnerListingPreviewScreen), findsNothing);
      expect(find.byType(ListVehicleScreen), findsOneWidget);
      expect(provider.currentStep, 3);
      expect(provider.confirmedAccuracy, isFalse);
      expect(provider.uploadedDocuments, {'rc'});
      expect(
        provider.getSelectedDocument('rc')?.fileName,
        'volvo_rc_doc.png',
      );
      expect(provider.photos.length, 3);
      expect(provider.selectedAmenities, contains('GPS Tracker'));
      expect(provider.serviceDistricts, contains('Chennai'));
    },
  );

  testWidgets(
    'OwnerListingPreviewScreen distinguishes empty/missing listing fields without showing dummy placeholders',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);
      // Clear default seeded photos, amenities, service areas, and trip types
      provider.removePhotoAt(1);
      provider.removePhotoAt(0);
      for (final amenity in provider.selectedAmenities.toList()) {
        provider.toggleAmenity(amenity);
      }
      for (final area in provider.serviceDistricts.toList()) {
        provider.removeServiceDistrict(area);
      }
      for (final trip in provider.selectedTripTypes.toList()) {
        provider.toggleTripType(trip);
      }
      provider.setSeatingCapacity('');
      provider.setMfgYear('');
      provider.setLuggageSpace('');

      final data = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: '   ',
        regNumber: '',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: OwnerListingPreviewScreen(data: data),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('No vehicle photos uploaded'), findsOneWidget);
      expect(find.text('Not provided'), findsWidgets);
      expect(find.text('No amenities selected'), findsOneWidget);
      expect(find.text('Not uploaded'), findsNWidgets(5));
      expect(find.text('Force Traveller'), findsNothing);
      expect(find.text('TN 38 AB 4567'), findsNothing);
      expect(find.text('Luxury Tourist Bus'), findsNothing);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 starts empty with hints, validates blank fields, formats registration numbers & seating capacity, and preserves cursor',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Text fields start empty with visible hints (not prefilled dummy values)
      for (final key in [
        'vehicle_type_input',
        'vehicle_name_input',
        'reg_number_input',
        'seating_capacity_input',
        'mfg_year_input',
        'luggage_space_input',
      ]) {
        final field = tester.widget<TextField>(find.byKey(ValueKey(key)));
        expect(field.controller?.text, isEmpty);
      }
      expect(find.text('Select or enter vehicle type'), findsOneWidget);
      expect(find.text('e.g. Force Traveller'), findsOneWidget);
      final regHint = tester
          .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
          .decoration
          ?.hintText;
      expect(regHint, isNotNull);
      expect(regHint, isNotEmpty);
      expect(find.text(regHint!), findsOneWidget);
      expect(find.text('e.g. 17 Seats'), findsOneWidget);
      expect(find.text('e.g. 2022'), findsOneWidget);
      expect(find.text('Yes / No'), findsOneWidget);

      // Hint text does not pass mandatory validation on Next click
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(
        provider.step1InvalidFields,
        {
          'vehicle_type',
          'vehicle_name',
          'reg_number',
          'seating_capacity',
          'mfg_year',
          'luggage_space',
          'fuel_type',
          'seating_configuration',
          'seating_layout',
          'ac_facility_type',
        },
      );

      // 2. Dropdown selections still work cleanly
      await tester.ensureVisible(
        find.byKey(const ValueKey('vehicle_type_dropdown_toggle')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Traveler'));
      await tester.pumpAndSettle();
      expect(provider.vehicleType, 'Traveler');

      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Urbania Executive',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(find.byKey(const ValueKey('luggage_space_input')), 'Yes');

      // 3. Seating Capacity formatter: appends 'Seats', never duplicates, passes int in API payload
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '49',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('seating_capacity_input')))
            .controller
            ?.text,
        '49 Seats',
      );
      expect(provider.seatingCapacityInt, 49);

      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '32 Seats',
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.byKey(const ValueKey('seating_capacity_input')))
            .controller
            ?.text,
        '32 Seats',
      );
      expect(provider.seatingCapacityInt, 32);

      // 4. Registration Number validation rejects invalid structures and blocks Step 2
      for (final invalidReg in [
        'TN 38 ABCD 4567',
        'TN 38 123 4567',
        '1234567890',
        'TN 38 AB',
        'TN 38 AB 45678',
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey('reg_number_input')),
          invalidReg,
        );
        await tester.ensureVisible(find.text('Next: Services & Photos'));
        await tester.tap(find.text('Next: Services & Photos'));
        await tester.pumpAndSettle();
        expect(provider.currentStep, 1);
        expect(provider.step1InvalidFields, contains('reg_number'));
      }

      // 5. Lowercase / unspaced valid formats auto-format and pass validation
      for (final pair in [
        ('tn37a4567', 'TN 37 A 4567'),
        ('tn01abc1234', 'TN 01 ABC 1234'),
        ('tn38ab4567', 'TN 38 AB 4567'),
      ]) {
        await tester.enterText(
          find.byKey(const ValueKey('reg_number_input')),
          pair.$1,
        );
        await tester.pumpAndSettle();
        final displayed = tester
            .widget<TextField>(find.byKey(const ValueKey('reg_number_input')))
            .controller
            ?.text;
        expect(displayed, pair.$2);
      }

      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Dual Chiller');
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      final payload = provider.buildSaveDetailsPayload(
        vehicleName: 'Urbania Executive',
        regNumber: 'TN 38 AB 4567',
      );
      expect(payload?['reg_number'], 'TN 38 AB 4567');
      expect(payload?['seating_capacity'], 32);
      expect(payload?['seating_capacity'], isA<int>());
    },
  );

  test(
    'IndianVehicleRegNumberFormatter & SeatingCapacitySeatsFormatter handle all formats, cursor positions, and validation rules',
    () {
      const regFormatter = IndianVehicleRegNumberFormatter();
      const seatsFormatter = SeatingCapacitySeatsFormatter();

      // Valid formats (1/2 RTO digits, 1/2/3 series letters, 1..4 reg digits)
      for (final valid in [
        'TN 38 AB 4567',
        'TN 37 A 4567',
        'TN 01 ABC 1234',
        'KA 05 AB 1234',
        'KL 07 A 1234',
        'TN 7 A 1',
        'DL 1 C 123',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(valid),
          isTrue,
          reason: '$valid should be valid',
        );
      }

      // Invalid formats
      for (final invalid in [
        '',
        'TN 38 ABCD 4567',
        'TN 38 123 4567',
        '1234567890',
        'TN 38 AB',
        'TN 38 AB 45678',
      ]) {
        expect(
          FormValidationHelper.isValidIndianVehicleRegNumber(invalid),
          isFalse,
          reason: '$invalid should be invalid',
        );
      }

      // Middle-of-string cursor preservation for reg formatter: 'TN 38 A|B 4567' -> insert 'c' -> 'TN 38 AC|B 4567'
      final regEdited = regFormatter.formatEditUpdate(
        const TextEditingValue(
          text: 'TN 38 AB 4567',
          selection: TextSelection.collapsed(offset: 7),
        ),
        const TextEditingValue(
          text: 'TN 38 AcB 4567',
          selection: TextSelection.collapsed(offset: 8),
        ),
      );
      expect(regEdited.text, 'TN 38 ACB 4567');
      expect(regEdited.selection.extentOffset, 8);

      // Seating formatter: numeric -> '49 Seats', duplicate prevented, backspace from end works
      final seatsTyped = seatsFormatter.formatEditUpdate(
        const TextEditingValue(text: '', selection: TextSelection.collapsed(offset: 0)),
        const TextEditingValue(text: '49', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(seatsTyped.text, '49 Seats');
      expect(seatsTyped.selection.extentOffset, 2);

      final noDuplicate = seatsFormatter.formatEditUpdate(
        seatsTyped,
        const TextEditingValue(
          text: '49 Seats Seats',
          selection: TextSelection.collapsed(offset: 14),
        ),
      );
      expect(noDuplicate.text, '49 Seats');

      final backspaced = seatsFormatter.formatEditUpdate(
        const TextEditingValue(
          text: '49 Seats',
          selection: TextSelection.collapsed(offset: 8),
        ),
        const TextEditingValue(
          text: '49 Seat',
          selection: TextSelection.collapsed(offset: 7),
        ),
      );
      expect(backspaced.text, '4 Seats');
      expect(backspaced.selection.extentOffset, 1);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 Others amenity displays dynamic selected count badge (0..5) and preserves checkbox selections',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = OwnerVehicleListingProvider()..setCurrentStep(2);
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: const MaterialApp(
              home: ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Text othersBadgeText() => tester.widget<Text>(
            find.descendant(
              of: find.byKey(const ValueKey('others_amenities_count_badge')),
              matching: find.byType(Text),
            ),
          );

      // Initially 0 additional amenities selected
      expect(othersBadgeText().data, '0');

      // Open sheet and select 1 option (GPS Tracker) -> badge updates immediately to 1
      await tester.ensureVisible(find.text('Others'));
      await tester.tap(find.text('Others'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GPS Tracker'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '1');

      // Select 2nd and 3rd options -> badge updates to 2, then 3
      await tester.tap(find.text('First Aid Box'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '2');

      await tester.tap(find.text('Water Bottle Holder'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '3');

      // Select remaining 2 -> all 5 selected -> badge updates to 5
      await tester.tap(find.text('Reading Light'));
      await tester.tap(find.text('Fire Extinguisher'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '5');

      // Close sheet via Done and reopen -> all 5 remain checked
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '5');

      await tester.tap(find.text('Others'));
      await tester.pumpAndSettle();
      final checkboxes = tester.widgetList<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(checkboxes.length, 5);
      expect(checkboxes.every((c) => c.value == true), isTrue);

      // Deselect 2 -> count 3; deselect remaining 3 -> count 0 (Others parent not counted)
      await tester.tap(find.text('GPS Tracker'));
      await tester.tap(find.text('First Aid Box'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '3');

      await tester.tap(find.text('Water Bottle Holder'));
      await tester.tap(find.text('Reading Light'));
      await tester.tap(find.text('Fire Extinguisher'));
      await tester.pumpAndSettle();
      expect(othersBadgeText().data, '0');
      expect(provider.selectedAmenities.contains('Others'), isFalse);
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 Add Vehicle Photo bottom sheet renders without horizontal overflow on narrow and regular mobile widths',
    (WidgetTester tester) async {
      for (final screenSize in [const Size(320, 640), const Size(412, 915)]) {
        tester.view.physicalSize = screenSize;
        tester.view.devicePixelRatio = 1.0;

        final provider = OwnerVehicleListingProvider()..setCurrentStep(2);

        await tester.pumpWidget(
          _wrapWithProviders(
            ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
              value: provider,
              child: const MaterialApp(
                home: ListVehicleScreen(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.byKey(const ValueKey('add_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Add Vehicle Photo'), findsOneWidget);
        expect(
          find.text('Upload photos from gallery or capture with camera'),
          findsOneWidget,
        );
        expect(find.text('Gallery'), findsOneWidget);
        expect(find.text('Camera'), findsOneWidget);

        // Verify subtitle stays inside screen width bounds without clipping
        final subtitleRect = tester.getRect(
          find.text('Upload photos from gallery or capture with camera'),
        );
        expect(subtitleRect.right, lessThanOrEqualTo(screenSize.width));

        // Verify Gallery option triggers cleanly and dismisses bottom sheet
        await tester.tap(find.text('Gallery'));
        await tester.pumpAndSettle();
        expect(find.text('Add Vehicle Photo'), findsNothing);
        expect(tester.takeException(), isNull);

        // Reopen and verify Camera option works cleanly too
        await tester.ensureVisible(
          find.byKey(const ValueKey('add_photo_button')),
        );
        await tester.tap(find.byKey(const ValueKey('add_photo_button')));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Camera'));
        await tester.pumpAndSettle();
        expect(find.text('Add Vehicle Photo'), findsNothing);
        expect(tester.takeException(), isNull);

        provider.dispose();
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      }
    },
  );

  test(
    'Unified Owner-to-Traveller vehicle category mapping handles presets and legacy values',
    () {
      expect(
        OwnerVehicleListingProvider.vehicleTypeOptions,
        equals(const ['Luxury Bus', 'Traveler', 'Coach Van', 'Urbania']),
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Luxury Bus',
        ),
        TravellerHomeProvider.categoryBus,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Traveler',
        ),
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Coach Van',
        ),
        TravellerHomeProvider.categoryVan,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Urbania',
        ),
        TravellerHomeProvider.categoryUrbania,
      );
      // Backward compatibility for legacy records
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Mini Bus',
        ),
        TravellerHomeProvider.categoryBus,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Tempo Traveller',
        ),
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(
        OwnerVehicleListingProvider.mapOwnerVehicleTypeToTravellerCategory(
          'Van',
        ),
        TravellerHomeProvider.categoryVan,
      );

      final ownerProvider = OwnerVehicleListingProvider();
      addTearDown(ownerProvider.dispose);
      ownerProvider.setVehicleType('Coach Van');
      expect(
        ownerProvider.mappedTravellerCategory,
        TravellerHomeProvider.categoryVan,
      );
      expect(ownerProvider.isPresetVehicleType, isTrue);
    },
  );

  testWidgets(
    'Owner Vehicle Listing Step 1 dropdown displays exact 4 updated vehicle types',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      await tester.pumpWidget(
        _wrapWithProviders(
          const MaterialApp(home: ListVehicleScreen()),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();

      expect(find.text('Luxury Bus'), findsOneWidget);
      expect(find.text('Traveler'), findsOneWidget);
      expect(find.text('Coach Van'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      expect(find.text('Mini Bus'), findsNothing);
      expect(find.text('Mini-Bus'), findsNothing);
    },
  );

  testWidgets(
    'Home category taps filter Vehicle tab via IndexedStack, empty states recover, and direct tab shows full fleet',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
      final wishlistProvider = WishlistProvider();
      addTearDown(homeProvider.dispose);
      addTearDown(wishlistProvider.dispose);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
            ChangeNotifierProvider<WishlistProvider>.value(
              value: wishlistProvider,
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(
              value: homeProvider,
            ),
            ChangeNotifierProvider<EnquiryProvider>(
              create: (_) => EnquiryProvider(),
            ),
            ChangeNotifierProvider<BookingProvider>(
              create: (_) => BookingProvider(),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap Bus category on Home -> opens Vehicle tab filtered to Bus
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_bus')));
      await tester.tap(find.byKey(const ValueKey('home_category_bus')));
      await tester.pumpAndSettle();

      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );
      expect(find.text('Available Fleet'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNWidgets(2));
      expect(find.text('Traveller Van'), findsNothing);

      // 2. Return Home and tap Vehicle tab directly -> clears category filter and shows full fleet
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(find.text('Tourist Bus'), findsNWidgets(2));
      expect(find.text('Traveller Van'), findsOneWidget);

      // 3. Return Home and tap Tempo Traveller -> filters to Traveller Van
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryTempoTraveller,
      );
      expect(find.text('Traveller Van'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // 4. Return Home and tap Van -> shows the 2 demo Van vehicles
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_van')));
      await tester.tap(find.byKey(const ValueKey('home_category_van')));
      await tester.pumpAndSettle();
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryVan,
      );
      expect(find.text('Tourist Van'), findsOneWidget);
      expect(find.text('Premium Travel Van'), findsOneWidget);
      expect(find.text('Tourist Bus'), findsNothing);

      // 5. Verify empty category state and View All Vehicles recovery when a fleet has 0 Vans
      homeProvider.setCatalogVehicles(const [
        {
          'title': 'Tourist Bus',
          'ownerVehicleType': 'Luxury Bus',
          'rating': '4.7',
          'reviews': '(210)',
          'image':
              'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png',
          'tags': [
            {
              'icon': 'Assets/traveller_module/home_assets/seat_icon_1.png',
              'label': '44 Seater',
            },
          ],
          'featureIcon': 'Assets/traveller_module/home_assets/music_icon_1.png',
          'feature': 'Audio & Mic System',
        },
      ]);
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('vehicle_catalog_empty_state')),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey('vehicle_catalog_show_all_button')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.selectedCatalogCategory, isNull);
      expect(find.text('Tourist Bus'), findsOneWidget);

      // 6. Populate catalog with all 4 Owner types and verify Van, Urbania, and details/wishlist
      const seatTagIcon =
          'Assets/traveller_module/home_assets/seat_icon_1.png';
      const acTagIcon = 'Assets/traveller_module/home_assets/ac_icone_1.png';
      const musicFeatureIcon =
          'Assets/traveller_module/home_assets/music_icon_1.png';
      const busAsset =
          'Assets/traveller_module/home_assets/vehicle_example_image_1 (1).png';
      const vanAsset =
          'Assets/traveller_module/home_assets/vehicle_example_image_2.png';

      homeProvider.setCatalogVehicles(const [
        {
          'title': 'Mercedes Luxury Coach',
          'ownerVehicleType': 'Luxury Bus',
          'rating': '4.9',
          'reviews': '(40)',
          'description': 'Luxury coach for long trips',
          'image': busAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'Audio & Mic System',
          'tags': [
            {'icon': seatTagIcon, 'label': '45 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Force Tempo Traveler',
          'ownerVehicleType': 'Traveler',
          'rating': '4.8',
          'reviews': '(25)',
          'description': 'Comfortable group traveler',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'USB Ports onboard',
          'tags': [
            {'icon': seatTagIcon, 'label': '17 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Executive Coach Van',
          'ownerVehicleType': 'Coach Van',
          'rating': '4.7',
          'reviews': '(18)',
          'description': 'Compact coach van',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'USB Ports onboard',
          'tags': [
            {'icon': seatTagIcon, 'label': '12 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
        {
          'title': 'Force Urbania Premium',
          'ownerVehicleType': 'Urbania',
          'rating': '5.0',
          'reviews': '(32)',
          'description': 'Premium Urbania van',
          'image': vanAsset,
          'featureIcon': musicFeatureIcon,
          'feature': 'Audio & Mic System',
          'tags': [
            {'icon': seatTagIcon, 'label': '16 Seater'},
            {'icon': acTagIcon, 'label': 'AC'},
          ],
        },
      ]);

      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania Premium'), findsOneWidget);
      expect(find.text('Executive Coach Van'), findsNothing);
      expect(find.text('Force Tempo Traveler'), findsNothing);
      expect(find.text('Mercedes Luxury Coach'), findsNothing);

      // Verify switching category dynamically while Vehicle tab is open
      homeProvider.selectCategoryAndOpenVehicles(
        TravellerHomeProvider.categoryVan,
      );
      await tester.pumpAndSettle();
      expect(find.text('Executive Coach Van'), findsOneWidget);
      expect(find.text('Force Urbania Premium'), findsNothing);

      // Verify Wishlist favourite toggle still works without triggering navigation
      final catalogFavHeart = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.tap(catalogFavHeart.first);
      await tester.pumpAndSettle();
      expect(wishlistProvider.isWishlisted('Executive Coach Van'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      // Verify View Details / card tap opens VehicleDetailsScreen with selected vehicle
      await tester.tap(find.text('Executive Coach Van'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Executive Coach Van'), findsWidgets);
    },
  );

  test(
    'TravellerHomeProvider live search maps categories, matches actual fields, respects missing data, and preserves filters',
    () {
      final homeProvider = TravellerHomeProvider();
      addTearDown(homeProvider.dispose);

      const keywordExpectations = <String, String>{
        'Bus': TravellerHomeProvider.categoryBus,
        'Tourist Bus': TravellerHomeProvider.categoryBus,
        'Luxury Bus': TravellerHomeProvider.categoryBus,
        'Traveler': TravellerHomeProvider.categoryTempoTraveller,
        'Traveller': TravellerHomeProvider.categoryTempoTraveller,
        'Tempo Traveller': TravellerHomeProvider.categoryTempoTraveller,
        'Van': TravellerHomeProvider.categoryVan,
        'Coach Van': TravellerHomeProvider.categoryVan,
        'Urbania': TravellerHomeProvider.categoryUrbania,
        '  bUs  ': TravellerHomeProvider.categoryBus,
        '  tEmPo tRaVeLlEr ': TravellerHomeProvider.categoryTempoTraveller,
      };

      for (final entry in keywordExpectations.entries) {
        expect(
          TravellerHomeProvider.matchingCategoriesForSearch(entry.key),
          equals(<String>[entry.value]),
          reason: 'Keyword "${entry.key}" should map to ${entry.value}',
        );
      }

      expect(
        TravellerHomeProvider.matchingCategoriesForSearch('Helicopter'),
        isEmpty,
      );

      // Searching must preserve existing category selection & advanced filters
      homeProvider.selectCategoryAndOpenVehicles(
        TravellerHomeProvider.categoryBus,
      );
      homeProvider.applyFilters(
        vehicleType: 'Tourist Bus',
        capacity: 'Any',
        amenities: const {'Air Conditioned'},
        fuelType: 'Any',
      );

      homeProvider.setSearchQuery('  bus ');
      expect(homeProvider.searchQuery, '  bus ');
      expect(homeProvider.normalizedSearchQuery, 'bus');
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));
      expect(homeProvider.filteredHomeVehicles.length, 2);

      homeProvider.clearSearchQuery();
      expect(homeProvider.searchQuery, isEmpty);
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );

      // Missing attributes (e.g. Fuel Type: Diesel) must NOT be fabricated
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Diesel',
      );
      expect(homeProvider.filteredHomeVehicles, isEmpty);
      homeProvider.resetFilters();
      expect(homeProvider.filteredHomeVehicles.length, 8);

      // Description matching works only when a description field exists
      expect(
        homeProvider.filterVehicles(
          const [
            {
              'title': 'Custom Coach',
              'description': 'Panoramic Himalayan Cruiser',
            },
          ],
          query: 'Himalayan',
        ),
        hasLength(1),
      );
      expect(
        homeProvider.filterVehicles(homeProvider.homeVehicles, query: 'Himalayan'),
        isEmpty,
      );
    },
  );

  testWidgets(
    'Traveller Home live search updates category images and Where To Go cards, preserves navigation, wishlist, details, and filters',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final homeProvider = TravellerHomeProvider();
      final wishlistProvider = WishlistProvider();
      addTearDown(() {
        wishlistProvider.remove('Luxury Tourist Bus');
        wishlistProvider.remove('Tempo Traveller');
        homeProvider.dispose();
        wishlistProvider.dispose();
      });

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
            ChangeNotifierProvider<WishlistProvider>.value(
              value: wishlistProvider,
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(
              value: homeProvider,
            ),
            ChangeNotifierProvider<EnquiryProvider>(
              create: (_) => EnquiryProvider(),
            ),
            ChangeNotifierProvider<BookingProvider>(
              create: (_) => BookingProvider(),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final searchField = find.byKey(const ValueKey('home_search_input'));
      expect(searchField, findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_search_clear_button')),
        findsNothing,
      );

      // Initially all 4 categories and all 4 Home cards appear
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 1. Search "Bus" -> Bus image + Bus cards only
      await tester.enterText(searchField, 'Bus');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_search_clear_button')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsNothing);
      expect(find.byKey(const ValueKey('home_category_urbania')), findsNothing);
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNothing);

      // Wishlist and VehicleDetailsScreen still work on filtered Home cards
      final homeFavIcon = find.descendant(
        of: find.byType(HomeScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.ensureVisible(homeFavIcon.first);
      await tester.pumpAndSettle();
      await tester.tap(homeFavIcon.first);
      await tester.pump();
      expect(wishlistProvider.isWishlisted('Luxury Tourist Bus'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      await tester.ensureVisible(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Tourist Bus').first);
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      Navigator.of(tester.element(find.byType(VehicleDetailsScreen))).pop();
      await tester.pumpAndSettle();

      // 2. Search "Tempo Traveller" -> Tempo Traveller image + Tempo Traveller cards
      await tester.enterText(searchField, 'Tempo Traveller');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) => w is Text && w.data == 'Tempo Traveller',
        ),
        findsNWidgets(2),
      );
      expect(find.text('Luxury Tourist Bus'), findsNothing);

      // 3. Search "Traveler" (case-insensitive + spaces) -> same Tempo Traveller match
      await tester.enterText(searchField, '  tRaVeLeR  ');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 4. Search "Van" -> Van category image + 2 demo Van cards
      await tester.enterText(searchField, 'Van');
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(find.byKey(const ValueKey('home_category_bus')), findsNothing);
      expect(find.text('Tourist Van'), findsOneWidget);
      expect(find.text('Premium Travel Van'), findsOneWidget);
      expect(find.text('Luxury Tourist Bus'), findsNothing);

      // 5. Search "Urbania" (mixed case) -> Urbania category image + 2 demo Urbania cards
      await tester.enterText(searchField, 'uRbAnIa');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsNothing);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);
      expect(find.text('Tourist Van'), findsNothing);

      // 6. Unknown query -> empty state + clear button restores full Home content
      await tester.enterText(searchField, 'Helicopter');
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('home_categories_empty')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('home_where_to_go_empty_state')),
        findsOneWidget,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('home_empty_clear_search_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_empty_clear_search_button')),
      );
      await tester.pumpAndSettle();

      expect(homeProvider.searchQuery, isEmpty);
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_tempo_traveller')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('home_category_van')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
      expect(find.text('Luxury Tourist Bus'), findsNWidgets(2));
      expect(find.text('Tempo Traveller'), findsNWidgets(2));

      // 7. Preserve advanced filters during search & verify search bar (X) clear
      homeProvider.applyFilters(
        vehicleType: 'Tourist Bus',
        capacity: 'Any',
        amenities: const {'Air Conditioned'},
        fuelType: 'Any',
      );
      await tester.enterText(searchField, 'Bus');
      await tester.pumpAndSettle();
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(homeProvider.selectedAmenities, contains('Air Conditioned'));

      // Category tap still navigates cleanly while search is active
      await tester.ensureVisible(find.byKey(const ValueKey('home_category_bus')));
      await tester.tap(find.byKey(const ValueKey('home_category_bus')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(
        homeProvider.selectedCatalogCategory,
        TravellerHomeProvider.categoryBus,
      );

      // Return to Home: search text and advanced filters stay intact
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      expect(homeProvider.searchQuery, 'Bus');
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');

      // Tap search bar (X) button restores all 4 categories; filters stay intact
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_search_clear_button')),
      );
      await tester.tap(
        find.byKey(const ValueKey('home_search_clear_button')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.searchQuery, isEmpty);
      expect(homeProvider.selectedVehicleType, 'Tourist Bus');
      expect(find.byKey(const ValueKey('home_category_bus')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('home_category_urbania')),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'Demo Van and Urbania vehicles work with category navigation, direct Vehicle tab, advanced filters, Reset All, Wishlist, and VehicleDetailsScreen',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Validate dedicated DemoVehicleData structure and explicit demo markers
      expect(DemoVehicleData.vanAndUrbaniaVehicles.length, 4);
      final demoVans = DemoVehicleData.vanAndUrbaniaVehicles
          .where((v) => v['category'] == TravellerHomeProvider.categoryVan)
          .toList();
      final demoUrbanias = DemoVehicleData.vanAndUrbaniaVehicles
          .where((v) => v['category'] == TravellerHomeProvider.categoryUrbania)
          .toList();
      expect(demoVans.length, 2);
      expect(demoUrbanias.length, 2);
      for (final demo in DemoVehicleData.vanAndUrbaniaVehicles) {
        expect(demo['isDemo'], isTrue);
        expect(demo['vehicle_id'], isA<String>());
        expect(demo['seatingCapacity'], isA<int>());
        expect(demo.containsKey('fuelType'), isFalse);
        expect(demo.containsKey('price'), isFalse);
      }

      final homeProvider = TravellerHomeProvider();
      final wishlistProvider = WishlistProvider();
      addTearDown(() {
        wishlistProvider.remove('Force Urbania 10 Seater');
        wishlistProvider.remove('Tourist Van');
        homeProvider.dispose();
        wishlistProvider.dispose();
      });

      // 2. Verify advanced filters against demo records (no fabricated Fuel Type)
      homeProvider.applyFilters(
        vehicleType: 'Luxury Van',
        capacity: '10-20 Seats',
        amenities: const {'Wi-Fi'},
        fuelType: 'Any',
      );
      expect(
        homeProvider.filteredCatalogVehicles.map((e) => e['title']),
        equals(const ['Premium Travel Van']),
      );

      // Filtering by Fuel Type returns empty because demo records omit fuelType
      homeProvider.applyFilters(
        vehicleType: 'All',
        capacity: 'Any',
        amenities: const {'All'},
        fuelType: 'Diesel',
      );
      expect(homeProvider.filteredCatalogVehicles, isEmpty);

      // Reset All restores full 7-vehicle catalog (3 existing + 4 demo)
      homeProvider.resetFilters();
      expect(homeProvider.filteredCatalogVehicles.length, 7);

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>(create: (_) => AuthProvider()),
            ChangeNotifierProvider<ThemeProvider>(
              create: (_) => ThemeProvider(),
            ),
            ChangeNotifierProvider<ProfileProvider>(
              create: (_) => ProfileProvider(),
            ),
            ChangeNotifierProvider<WishlistProvider>.value(
              value: wishlistProvider,
            ),
            ChangeNotifierProvider<TravellerHomeProvider>.value(
              value: homeProvider,
            ),
            ChangeNotifierProvider<EnquiryProvider>(
              create: (_) => EnquiryProvider(),
            ),
            ChangeNotifierProvider<BookingProvider>(
              create: (_) => BookingProvider(),
            ),
          ],
          child: const MaterialApp(home: HomeScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // 3. Direct Vehicle tab displays existing + demo vehicles across categories
      await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
      await tester.pumpAndSettle();
      expect(find.text('Tourist Bus'), findsWidgets);
      expect(find.text('Traveller Van'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Force Urbania 17 Seater'),
        300,
        scrollable: find.descendant(
          of: find.byType(VehicleCatalogScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);

      // 4. Tapping Urbania Home category shows only the 2 Urbania demo records
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();
      expect(homeProvider.currentNavIndex, 2);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('Force Urbania 17 Seater'), findsOneWidget);
      expect(find.text('Tourist Van'), findsNothing);
      expect(find.text('Tourist Bus'), findsNothing);

      // 5. Reset All in filter sheet works cleanly
      await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
      await tester.pumpAndSettle();
      final filterBtn = find.byWidgetPredicate(
        (w) =>
            w is Image &&
            w.image is AssetImage &&
            (w.image as AssetImage).assetName ==
                'Assets/traveller_module/home_assets/filter_icon_1.png',
      );
      await tester.ensureVisible(filterBtn);
      await tester.pumpAndSettle();
      await tester.tap(filterBtn);
      await tester.pumpAndSettle();
      final sheet = find.byType(BottomSheet);
      await tester.tap(
        find.descendant(of: sheet, matching: find.text('Wi-Fi')),
      );
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, contains('Wi-Fi'));
      await tester.tap(find.text('Reset All'));
      await tester.pumpAndSettle();
      expect(homeProvider.selectedAmenities, equals({'All'}));
      await tester.tap(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/cross_icon_3.png',
        ),
      );
      await tester.pumpAndSettle();

      // 6. Wishlist & VehicleDetailsScreen work for demo Urbania record
      await tester.ensureVisible(
        find.byKey(const ValueKey('home_category_urbania')),
      );
      await tester.tap(find.byKey(const ValueKey('home_category_urbania')));
      await tester.pumpAndSettle();

      final catalogHeart = find.descendant(
        of: find.byType(VehicleCatalogScreen),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName ==
                  'Assets/traveller_module/home_assets/hear_icon_2.png',
        ),
      );
      await tester.tap(catalogHeart.first);
      await tester.pumpAndSettle();
      expect(wishlistProvider.isWishlisted('Force Urbania 10 Seater'), isTrue);
      expect(find.byType(VehicleDetailsScreen), findsNothing);

      await tester.tap(find.text('Force Urbania 10 Seater'));
      await tester.pumpAndSettle();
      expect(find.byType(VehicleDetailsScreen), findsOneWidget);
      expect(find.text('Force Urbania 10 Seater'), findsOneWidget);
      expect(find.text('10 Seater'), findsOneWidget);
      expect(find.text('Urbania'), findsOneWidget);
      expect(find.text('Demo Preview'), findsOneWidget);
      expect(find.text('Demo Rate (N/A)'), findsOneWidget);
      expect(find.text('Verified'), findsNothing);
    },
  );

  test(
    'OwnerVehicleListingProvider validates Fuel Type, Seating Configuration, Seating Layout, conditional AC Facility Type, and Other custom values',
    () {
      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      expect(
        OwnerVehicleListingProvider.fuelTypeOptions,
        equals(const ['Diesel', 'Petrol', 'CNG', 'Electric', 'Other']),
      );
      expect(
        OwnerVehicleListingProvider.seatingConfigurationOptions,
        equals(const ['Seater', 'Sleeper', 'Semi-Sleeper', 'Other']),
      );
      expect(
        OwnerVehicleListingProvider.seatingLayoutOptions,
        equals(const ['2+2', '2+1', '3+2']),
      );
      expect(
        OwnerVehicleListingProvider.acFacilityTypeOptions,
        equals(const ['Single Chiller', 'Dual Chiller', 'Other']),
      );

      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('40 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');

      // Missing required new Step 1 fields fail validation (AC selected by default)
      expect(provider.hasAcAmenitySelected, isTrue);
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {
        'fuel_type',
        'seating_configuration',
        'seating_layout',
        'ac_facility_type',
      });

      // Selecting Other requires non-empty custom text for each field
      provider.setFuelType('Other');
      provider.setSeatingConfiguration('Other');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Other');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isFalse,
      );
      expect(provider.step1InvalidFields, {
        'custom_fuel_type',
        'custom_seating_configuration',
        'custom_ac_facility_type',
      });

      // Entering custom values passes & does NOT mutate dropdown option lists
      provider.setCustomFuelType('Bio-Diesel');
      provider.setCustomSeatingConfiguration('Lounge Chair');
      provider.setCustomAcFacilityType('Roof Split AC');
      expect(
        OwnerVehicleListingProvider.fuelTypeOptions.contains('Bio-Diesel'),
        isFalse,
      );
      expect(provider.resolvedFuelType, 'Bio-Diesel');
      expect(provider.resolvedSeatingConfiguration, 'Lounge Chair');
      expect(provider.resolvedAcFacilityType, 'Roof Split AC');
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isTrue,
      );

      // Switching from Other back to predefined clears custom values cleanly
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setAcFacilityType('Dual Chiller');
      expect(provider.customFuelType, isEmpty);
      expect(provider.customSeatingConfiguration, isEmpty);
      expect(provider.customAcFacilityType, isEmpty);
      expect(provider.resolvedFuelType, 'Diesel');
      expect(provider.resolvedSeatingConfiguration, 'Seater');
      expect(provider.resolvedAcFacilityType, 'Dual Chiller');

      // Deselecting AC in Step 2 preserves AC value internally, omits resolved/preview
      // AC value while hidden, and does not fail validation when AC is unselected
      provider.toggleAmenity('AC');
      expect(provider.hasAcAmenitySelected, isFalse);
      expect(provider.acFacilityType, 'Dual Chiller');
      expect(provider.resolvedAcFacilityType, isEmpty);
      expect(
        provider.validateStep1OnSubmit(
          vehicleName: 'Volvo Coach',
          regNumber: 'TN 38 AB 1234',
        ),
        isTrue,
      );

      final previewWithoutAc = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 1234',
      );
      expect(previewWithoutAc.fuelType, 'Diesel');
      expect(previewWithoutAc.sleeperType, 'Seater');
      expect(previewWithoutAc.seatingLayout, '2+2');
      expect(previewWithoutAc.acFacilityType, isNull);

      // Re-enabling AC restores AC Facility Type without data loss
      provider.toggleAmenity('AC');
      expect(provider.hasAcAmenitySelected, isTrue);
      expect(provider.resolvedAcFacilityType, 'Dual Chiller');
      final previewWithAc = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo Coach',
        regNumber: 'TN 38 AB 1234',
      );
      expect(previewWithAc.acFacilityType, 'Dual Chiller');
    },
  );

  testWidgets(
    'ListVehicleScreen Step 1 renders Fuel Type, Seating Configuration, Seating Layout, and conditional AC Facility Type with Other inputs and Back/Next persistence',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const ListVehicleScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Fill existing 6 Step 1 fields cleanly
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '44',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );

      // 1. Check Fuel Type options & Other custom input hint + validation
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      for (final opt in ['Diesel', 'Petrol', 'CNG', 'Electric', 'Other']) {
        expect(find.text(opt), findsOneWidget);
      }
      await tester.tap(find.text('Other'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('custom_fuel_type_input')), findsOneWidget);
      expect(find.text('Enter your vehicle fuel type'), findsOneWidget);

      // 2. Check Seating Configuration options & Other custom input hint
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      for (final opt in ['Seater', 'Sleeper', 'Semi-Sleeper', 'Other']) {
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text(opt),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
        findsOneWidget,
      );
      expect(find.text('Enter seating configuration'), findsOneWidget);

      // 3. Check Seating Layout has exact 3 options and NO Other option
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('2+2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('2+1'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('3+2'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
        findsNothing,
      );
      await tester.tap(find.text('2+1'));
      await tester.pumpAndSettle();

      // 4. AC Facility Type visible (AC is selected by default); test Other option & hint
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('ac_facility_type_dropdown')));
      await tester.pumpAndSettle();
      for (final opt in ['Single Chiller', 'Dual Chiller', 'Other']) {
        expect(
          find.descendant(
            of: find.byType(PopupMenuItem<String>),
            matching: find.text(opt),
          ),
          findsOneWidget,
        );
      }
      await tester.tap(
        find.descendant(
          of: find.byType(PopupMenuItem<String>),
          matching: find.text('Other'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
        findsOneWidget,
      );
      expect(find.text('Enter AC facility type'), findsOneWidget);

      // Submitting with blank Other custom inputs must fail and highlight custom fields
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.step1InvalidFields, {
        'custom_fuel_type',
        'custom_seating_configuration',
        'custom_ac_facility_type',
      });

      // Enter custom text for Other fields
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_fuel_type_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_fuel_type_input')),
        'Hydrogen',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_seating_configuration_input')),
        'Custom Executive',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('custom_ac_facility_type_input')),
        'Multi-Zone Chiller',
      );
      await tester.pumpAndSettle();

      // Advance to Step 2 and return Back to Step 1 -> custom values preserved
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 2);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(provider.currentStep, 1);
      expect(provider.resolvedFuelType, 'Hydrogen');
      expect(provider.resolvedSeatingConfiguration, 'Custom Executive');
      expect(provider.seatingLayout, '2+1');
      expect(provider.resolvedAcFacilityType, 'Multi-Zone Chiller');

      // Deselect AC in Step 2 -> AC Facility Type field hides on Step 1 without losing stored value
      await tester.ensureVisible(find.text('Next: Services & Photos'));
      await tester.tap(find.text('Next: Services & Photos'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AC'));
      await tester.pumpAndSettle();
      expect(provider.hasAcAmenitySelected, isFalse);

      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('ac_facility_type_dropdown')), findsNothing);
      expect(provider.acFacilityType, 'Other');
      expect(provider.customAcFacilityType, 'Multi-Zone Chiller');

      // Switching Fuel Type from Other to Diesel clears custom text & hides input
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('custom_fuel_type_input')), findsNothing);
      expect(provider.customFuelType, isEmpty);
      expect(provider.resolvedFuelType, 'Diesel');
    },
  );

  test(
    'Step 2 unit rules: photo validation rejects PDF/invalid/empty/>=5MB, slots stay independent, Others never enters amenities, and step2FieldErrors populate clearly',
    () {
      // Photo validator rules (distinct from Step 3 PDF rules)
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '',
          fileSizeBytes: 1024,
        ),
        isNotNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/rc_doc.pdf',
          fileSizeBytes: 1024,
        ),
        contains('PDF'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/readme.txt',
          fileSizeBytes: 1024,
        ),
        contains('Invalid photo format'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/empty.jpg',
          fileSizeBytes: 0,
        ),
        contains('empty'),
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/unverified.jpg',
          fileSizeBytes: null,
        ),
        isNotNull,
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/exact5mb.jpg',
          fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes,
        ),
        'Photo size must be below 5 MB.',
      );
      expect(
        FormValidationHelper.validateVehiclePhotoFile(
          fileNameOrPath: '/tmp/valid.webp',
          fileSizeBytes: 512000,
        ),
        isNull,
      );

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      // Independent Exterior & Interior slot deletion/replacement
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.hasInteriorPhoto, isTrue);
      provider.clearExteriorPhoto();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(provider.interiorPhoto?['label'], 'Interior');

      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(provider.step2InvalidFields, contains('photos'));
      expect(
        provider.step2FieldErrors['photos'],
        'Please add an Exterior vehicle photo.',
      );

      // Invalid photo does not populate Exterior slot
      final badPhotoErr = provider.validateAndSetVehiclePhoto(
        slot: OwnerVehicleListingProvider.exteriorPhotoSlot,
        fileNameOrPath: '/tmp/wrong.pdf',
        fileSizeBytes: 1024,
      );
      expect(badPhotoErr, isNotNull);
      expect(provider.hasExteriorPhoto, isFalse);

      // Valid Exterior photo restores Exterior while preserving Interior
      final okExteriorErr = provider.validateAndSetVehiclePhoto(
        slot: OwnerVehicleListingProvider.exteriorPhotoSlot,
        fileNameOrPath: '/tmp/new_exterior.png',
        fileSizeBytes: 2048,
      );
      expect(okExteriorErr, isNull);
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.exteriorPhoto?['label'], 'Exterior');
      expect(provider.hasInteriorPhoto, isTrue);

      // Deleting Interior independently gives Interior error
      provider.clearInteriorPhoto();
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.hasInteriorPhoto, isFalse);
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(
        provider.step2FieldErrors['photos'],
        'Please add an Interior vehicle photo.',
      );

      // Restore Interior & verify max 5 photos
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.interiorPhotoSlot,
          fileNameOrPath: '/tmp/new_interior.jpg',
          fileSizeBytes: 2048,
        ),
        isNull,
      );
      for (int i = 0; i < 3; i++) {
        expect(
          provider.validateAndSetVehiclePhoto(
            slot: OwnerVehicleListingProvider.additionalPhotoSlot,
            fileNameOrPath: '/tmp/extra_$i.jpg',
            fileSizeBytes: 1024,
          ),
          isNull,
        );
      }
      expect(provider.photos.length, 5);
      expect(
        provider.validateAndSetVehiclePhoto(
          slot: OwnerVehicleListingProvider.additionalPhotoSlot,
          fileNameOrPath: '/tmp/extra_overflow.jpg',
          fileSizeBytes: 1024,
        ),
        contains('Maximum of 5'),
      );

      // Others marker cannot be saved into selectedAmenities or exported payloads
      provider.toggleAmenity('Others');
      provider.toggleAmenity('GPS Tracker');
      provider.toggleAmenity('First Aid Box');
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedExtraAmenitiesCount, 2);

      // Prepare Step 1 + Step 3 minimally to inspect payload & preview cleanliness
      provider.setVehicleType('Luxury Bus');
      provider.setSeatingCapacity('44 Seats');
      provider.setMfgYear('2024');
      provider.setLuggageSpace('Yes');
      provider.setFuelType('Diesel');
      provider.setSeatingConfiguration('Seater');
      provider.setSeatingLayout('2+2');
      provider.setAcFacilityType('Single Chiller');
      provider.setConfirmedTerms(true);
      final preview = OwnerListingPreviewData.fromListingState(
        provider,
        vehicleName: 'Volvo B11R',
        regNumber: 'TN 38 AB 4567',
      );
      expect(preview.amenities, isNot(contains('Others')));
      expect(preview.extraAmenities, containsAll(['GPS Tracker', 'First Aid Box']));
      final payload = provider.buildSubmitReviewPayload(
        vehicleName: 'Volvo B11R',
        regNumber: 'TN 38 AB 4567',
      );
      expect(payload, isNotNull);
      expect((payload!['amenities'] as List), isNot(contains('Others')));
      expect(
        (payload['amenities'] as List),
        containsAll(['GPS Tracker', 'First Aid Box']),
      );

      // Service Area and Trip Types field-level error messages
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      expect(provider.validateStep2OnSubmit(), isFalse);
      expect(
        provider.step2FieldErrors['service_area'],
        'Please add at least one service area.',
      );
      expect(
        provider.step2FieldErrors['trip_types'],
        'Please select at least one trip type.',
      );
    },
  );

  testWidgets(
    'ListVehicleScreen Step 2 maintains independent Exterior/Interior slots, validates picked photos, excludes Others sentinel from amenities, shows inline errors, and preserves slots across Back/Next',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        tester.view.resetViewInsets();
      });

      final provider = OwnerVehicleListingProvider();
      addTearDown(provider.dispose);

      final tempDir = await Directory.systemTemp.createTemp('true_bus_step2_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final validPngFile = File('${tempDir.path}/picked_photo.png')
        ..writeAsBytesSync(_kValidPngBytes);
      final validExtraFile = File('${tempDir.path}/picked_extra.jpg')
        ..writeAsBytesSync(_kValidPngBytes);

      PickedDocumentData? nextPickedPhoto;

      await tester.pumpWidget(
        _wrapWithProviders(
          ChangeNotifierProvider<OwnerVehicleListingProvider>.value(
            value: provider,
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: ListVehicleScreen(
                vehiclePhotoPicker: (_) async => nextPickedPhoto,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Advance cleanly from Step 1 to Step 2
      await tester.tap(find.byKey(const ValueKey('vehicle_type_dropdown_toggle')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Luxury Bus'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('vehicle_name_input')),
        'Volvo B11R',
      );
      await tester.enterText(
        find.byKey(const ValueKey('reg_number_input')),
        'TN 38 AB 4567',
      );
      await tester.enterText(
        find.byKey(const ValueKey('seating_capacity_input')),
        '44',
      );
      await tester.enterText(find.byKey(const ValueKey('mfg_year_input')), '2024');
      await tester.enterText(
        find.byKey(const ValueKey('luggage_space_input')),
        'Yes',
      );
      await tester.ensureVisible(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.tap(find.byKey(const ValueKey('fuel_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Diesel'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.tap(
        find.byKey(const ValueKey('seating_configuration_dropdown')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Seater'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('seating_layout_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('seating_layout_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2+2'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const ValueKey('ac_facility_type_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('ac_facility_type_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Single Chiller'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('next_step1_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('vehicle_photos_card')), findsOneWidget);

      // 1. Delete Exterior -> Interior remains intact; Exterior empty slot shown
      await tester.tap(find.byKey(const ValueKey('remove_photo_exterior_button')));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(
        find.byKey(const ValueKey('add_exterior_photo_button')),
        findsOneWidget,
      );
      expect(find.text('Interior'), findsOneWidget);

      // Trigger Step 2 Next validation -> inline photo error appears below card
      await tester.ensureVisible(find.byKey(const ValueKey('next_step2_button')));
      await tester.tap(find.byKey(const ValueKey('next_step2_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('step2_photos_error_text')),
        findsOneWidget,
      );
      expect(
        find.text('Please add an Exterior vehicle photo.'),
        findsOneWidget,
      );

      // 2. Tap + Add Photo when Exterior is missing -> rejects PDF & oversized >= 5 MB
      await tester.ensureVisible(find.byKey(const ValueKey('add_photo_button')));
      nextPickedPhoto = const PickedDocumentData(
        fileName: 'bad_doc.pdf',
        filePath: '/tmp/bad_doc.pdf',
        fileSizeBytes: 2048,
      );
      await tester.tap(find.byKey(const ValueKey('add_photo_button')));
      await tester.pumpAndSettle();
      expect(find.text('Exterior Photo'), findsOneWidget);
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(
        find.text(
          'PDF files are not allowed for vehicle photos. Please choose a JPG, PNG, or WEBP image.',
        ),
        findsOneWidget,
      );

      // Oversized >= 5 MB rejected
      nextPickedPhoto = PickedDocumentData(
        fileName: 'huge.jpg',
        filePath: '/tmp/huge.jpg',
        fileSizeBytes: FormValidationHelper.maxVehiclePhotoSizeBytes,
      );
      await tester.tap(find.byKey(const ValueKey('add_exterior_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isFalse);
      expect(find.text('Photo size must be below 5 MB.'), findsOneWidget);

      // Valid < 5 MB PNG via Camera fills Exterior slot independently
      nextPickedPhoto = PickedDocumentData(
        fileName: 'picked_photo.png',
        filePath: validPngFile.path,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('add_exterior_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Camera'));
      await tester.pumpAndSettle();
      expect(provider.hasExteriorPhoto, isTrue);
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(provider.exteriorPhoto?['label'], 'Exterior');
      expect(provider.hasInteriorPhoto, isTrue);

      // Optional Additional photo added via + Add Photo
      nextPickedPhoto = PickedDocumentData(
        fileName: 'picked_extra.jpg',
        filePath: validExtraFile.path,
        fileSizeBytes: _kValidPngBytes.length,
      );
      await tester.tap(find.byKey(const ValueKey('add_photo_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gallery'));
      await tester.pumpAndSettle();
      expect(provider.additionalPhotos.length, 1);

      // 3. Others amenity sheet selects extra amenities without adding 'Others' sentinel
      await tester.ensureVisible(find.text('Others'));
      await tester.tap(find.text('Others'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('GPS Tracker'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('First Aid Box'));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.close_rounded).last);
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('others_amenities_count_badge')),
          matching: find.text('2'),
        ),
        findsOneWidget,
      );
      expect(provider.selectedAmenities, isNot(contains('Others')));
      expect(provider.selectedAmenities, containsAll(['GPS Tracker', 'First Aid Box']));

      // 4. Back -> Next preserves Exterior, Interior & Additional photo slots
      await tester.ensureVisible(
        find.byKey(const ValueKey('listing_step2_back_button')),
      );
      await tester.tap(find.byKey(const ValueKey('listing_step2_back_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('next_step1_button')));
      await tester.pumpAndSettle();
      expect(provider.exteriorPhoto?['path'], validPngFile.path);
      expect(provider.hasInteriorPhoto, isTrue);
      expect(provider.additionalPhotos.length, 1);

      // 5. Missing Service Area and Trip Types show inline field errors on Next click
      provider.removeServiceDistrict('Coimbatore');
      provider.removeServiceDistrict('Ooty');
      provider.toggleTripType('One Way');
      provider.toggleTripType('Round Trip');
      provider.toggleTripType('Outstation');
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('next_step2_button')));
      await tester.tap(find.byKey(const ValueKey('next_step2_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('step2_service_area_error_text')),
        findsOneWidget,
      );
      expect(
        find.text('Please add at least one service area.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('step2_trip_types_error_text')),
        findsOneWidget,
      );
      expect(
        find.text('Please select at least one trip type.'),
        findsOneWidget,
      );

      // Restore Service Area & Trip Type -> Next succeeds cleanly to Step 3
      provider.addServiceDistrict('Coimbatore');
      provider.toggleTripType('One Way');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('next_step2_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('submit_review_button')), findsOneWidget);
      expect(provider.step2FieldErrors, isEmpty);
    },
  );
}

final Uint8List _kValidPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakeDocumentPickerService implements DocumentPickerService {
  PickedDocumentData? nextCameraResult;
  PickedDocumentData? nextGalleryResult;
  PickedDocumentData? nextFileResult;

  @override
  Future<PickedDocumentData?> pickFromCamera() async => nextCameraResult;

  @override
  Future<PickedDocumentData?> pickFromGallery() async => nextGalleryResult;

  @override
  Future<PickedDocumentData?> pickDocumentFile() async => nextFileResult;
}

class _ThrowingSecureStorage extends FlutterSecureStorage {
  const _ThrowingSecureStorage();

  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async {
    throw PlatformException(code: 'STORAGE_CORRUPTED', message: 'Key unreadable');
  }
}
