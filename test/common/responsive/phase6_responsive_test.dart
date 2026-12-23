import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_booking_details_screen.dart';
import 'package:true_travels/owner_module/bookings/presentation/owner_bookings_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/owner_module/home/presentation/widgets/owner_bottom_navigation_bar.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/slots/presentation/owner_manage_slots_screen.dart';
import 'package:true_travels/owner_module/subscription/presentation/owner_subscription_screen.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/traveller_module/features/enquiries/presentation/my_enquiry_screen.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/profile_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_catalog_screen.dart';
import 'package:true_travels/traveller_module/features/vehicles/presentation/vehicle_details_screen.dart';
import 'package:true_travels/traveller_module/features/wishlist/presentation/wishlist_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import 'package:true_travels/traveller_module/home_screen/widgets/curved_bottom_navigation_bar.dart';
import 'package:true_travels/utils/screen_util.dart';
import '../../helpers/test_helpers.dart';

void main() {
  Future<void> pumpResponsiveWidget(
    WidgetTester tester, {
    required Size size,
    required Widget child,
    double textScale = 1.0,
    EdgeInsets viewInsets = EdgeInsets.zero,
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    tester.view.viewInsets = FakeViewPadding(
      left: viewInsets.left,
      top: viewInsets.top,
      right: viewInsets.right,
      bottom: viewInsets.bottom,
    );
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      FlutterSecureStorage.setMockInitialValues({});
    });

    await tester.pumpWidget(
      wrapWithProviders(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              textScaler: TextScaler.linear(textScale),
              viewInsets: viewInsets,
            ),
            child: child,
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  group('Phase 6 – ScreenUtil Responsive Foundation', () {
    testWidgets('ScreenUtil clamps width and height across phone, tablet, and landscape', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(320, 640)),
            child: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                expect(ScreenUtil.isTablet, isFalse);
                expect(ScreenUtil.isLandscape, isFalse);
                expect((100).w, closeTo(88.88, 0.2));
                expect((100).h, closeTo(80.0, 0.01));
                expect(ScreenUtil.maxContentWidth, 320.0);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(768, 1024)),
            child: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                expect(ScreenUtil.isTablet, isTrue);
                expect(ScreenUtil.isLandscape, isFalse);
                expect((100).w, closeTo(135.0, 0.01));
                expect((100).h, closeTo(128.0, 0.01));
                expect(ScreenUtil.maxContentWidth, 680.0);
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(size: Size(800, 360)),
            child: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                expect(ScreenUtil.isTablet, isTrue);
                expect(ScreenUtil.isLandscape, isTrue);
                expect((100).w, closeTo(135.0, 0.01));
                expect((100).h, closeTo(80.0, 0.01));
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
    });
  });

  group('Phase 6 – Customer Module Multi-Device & Keyboard Responsiveness', () {
    testWidgets('HomeScreen renders without overflow on small phone (320x640) at 1.4x text scale', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(320, 640),
        textScale: 1.4,
        child: const HomeScreen(),
      );

      expect(find.text('Find Your Travel Vehicle'), findsOneWidget);
      expect(find.byType(CurvedBottomNavigationBar), findsOneWidget);
    });

    testWidgets('HomeScreen hides CurvedBottomNavigationBar when keyboard is open', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(390, 844),
        viewInsets: const EdgeInsets.only(bottom: 300),
        child: const HomeScreen(),
      );

      expect(find.byType(CurvedBottomNavigationBar), findsNothing);
    });

    testWidgets('VehicleCatalogScreen uses 2-column grid on tablet (768x1024) and list on phone (412x915)', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(768, 1024),
        child: const VehicleCatalogScreen(),
      );

      expect(
        find.byKey(const ValueKey('vehicle_catalog_responsive_grid')),
        findsOneWidget,
      );

      await pumpResponsiveWidget(
        tester,
        size: const Size(412, 915),
        child: const VehicleCatalogScreen(),
      );

      expect(
        find.byKey(const ValueKey('vehicle_catalog_responsive_grid')),
        findsNothing,
      );
    });

    testWidgets('Customer detail, wishlist, booking, and enquiry screens fit landscape (800x360) and small phone (320x640) at 1.4x text', (
      WidgetTester tester,
    ) async {
      for (final Size screenSize in const [
        Size(320, 640),
        Size(800, 360),
        Size(768, 1024),
      ]) {
        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const VehicleDetailsScreen(),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const WishlistScreen(),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const Scaffold(body: MyEnquiryScreen()),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const BookingScreen(),
        );
      }
    });
  });

  group('Phase 6 – Owner Module Multi-Device, Dialogs & Keyboard Responsiveness', () {
    testWidgets('OwnerHomeScreen hides bottom navigation bar when keyboard is open and fits small phone + tablet at 1.4x', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(390, 844),
        viewInsets: const EdgeInsets.only(bottom: 300),
        child: const OwnerHomeScreen(),
      );
      expect(find.byType(OwnerBottomNavigationBar), findsNothing);

      for (final Size screenSize in const [
        Size(320, 640),
        Size(768, 1024),
        Size(800, 360),
      ]) {
        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const OwnerHomeScreen(),
        );
        expect(find.text("Today's Earnings"), findsOneWidget);
      }
    });

    testWidgets('OwnerBookings, OwnerManageSlots, OwnerSubscription, and ListingWorkspace fit small phone, tablet, and landscape at 1.4x', (
      WidgetTester tester,
    ) async {
      for (final Size screenSize in const [
        Size(320, 640),
        Size(768, 1024),
        Size(800, 360),
      ]) {
        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const OwnerBookingsScreen(showBottomNav: true),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const OwnerManageSlotsScreen(),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const OwnerSubscriptionScreen(),
        );

        await pumpResponsiveWidget(
          tester,
          size: screenSize,
          textScale: 1.4,
          child: const Scaffold(body: ListingWorkspaceScreen()),
        );
      }
    });

    testWidgets('Dialogs remain scrollable without overflow on short landscape (640x360) at 1.4x text scale', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(640, 360),
        textScale: 1.4,
        settle: false,
        child: const RoleSelectionDialog(phoneNumber: '9876543210'),
      );
      expect(find.byType(SingleChildScrollView), findsWidgets);

      await pumpResponsiveWidget(
        tester,
        size: const Size(640, 360),
        textScale: 1.4,
        child: const ProfileScreen(),
      );
      final logoutFinder = find.text('Logout');
      await tester.ensureVisible(logoutFinder);
      await tester.pumpAndSettle();
      await tester.tap(logoutFinder);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
    });

    testWidgets('OwnerBookingDetailsScreen Accept sheet scrolls cleanly on short landscape (640x360)', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(640, 360),
        textScale: 1.25,
        child: const OwnerBookingDetailsScreen(),
      );
      await tester.tap(find.text('✓ Accept'));
      await tester.pumpAndSettle();
      expect(find.text('Accept Booking Request?'), findsOneWidget);
    });
  });
}

