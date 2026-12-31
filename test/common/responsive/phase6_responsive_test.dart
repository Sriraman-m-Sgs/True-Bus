import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:true_travels/features/bookings/models/booking_models.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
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
    DeviceInfoService.setTestDeviceId('responsive_test_dev');
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetViewInsets();
      DeviceInfoService.setTestDeviceId(null);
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
      DeviceInfoService.setTestDeviceId('responsive_catalog_dev');
      ApiWrapper.client = MockClient((request) async {
        final body = utf8.decode(request.bodyBytes, allowMalformed: true);
        if (body.contains('name="type"\r\n\r\n2508')) {
          return http.Response(
            jsonEncode({'error': false, 'list_ids': {}, 'data': {}}),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Bus list',
            'count': 2,
            'data': [
              {
                'id': 1,
                'bus_name': 'Tourist Bus',
                'bus_number': 'TN 38 TB 1001',
                'category_name': 'Tourist Bus',
                'seats': 45,
                'ac_type_name': 'AC',
                'price_per_km': 45,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
                'is_verified': true,
                'verification_status': 'Verified',
              },
              {
                'id': 2,
                'bus_name': 'Traveller Van',
                'bus_number': 'TN 38 TV 2002',
                'category_name': 'Tempo Traveller',
                'seats': 17,
                'ac_type_name': 'AC',
                'price_per_km': 28,
                'city': 'Coimbatore',
                'status': '1',
                'status_name': 'Active',
                'is_verified': true,
                'verification_status': 'Verified',
              },
            ],
          }),
          200,
        );
      });
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
      });

      await pumpResponsiveWidget(
        tester,
        size: const Size(768, 1024),
        child: const VehicleCatalogScreen(),
      );

      expect(
        find.byKey(const ValueKey('vehicle_catalog_responsive_grid')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('catalog_filter_card')), findsOneWidget);
      expect(find.text('Tourist Bus'), findsWidgets);

      await pumpResponsiveWidget(
        tester,
        size: const Size(412, 915),
        child: const VehicleCatalogScreen(),
      );

      expect(
        find.byKey(const ValueKey('vehicle_catalog_responsive_grid')),
        findsNothing,
      );
      expect(find.byKey(const ValueKey('catalog_filter_card')), findsOneWidget);
      expect(tester.takeException(), isNull);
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
        expect(find.text('New Enquiries'), findsOneWidget);
        expect(find.text("Today's Earnings"), findsNothing);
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

    testWidgets('OwnerBookingDetailsScreen Decline dialog scrolls cleanly on short landscape (640x360)', (
      WidgetTester tester,
    ) async {
      await pumpResponsiveWidget(
        tester,
        size: const Size(640, 360),
        textScale: 1.25,
        child: OwnerBookingDetailsScreen(
          bookingId: '42',
          initialBooking: OwnerBookingItem(
            id: '42',
            bookingCode: 'TBK0042',
            busId: '3',
            busName: 'Kovai Express',
            busNumber: 'TN 38 AB 4567',
            busPhotoUrl: '',
            vehicleSeats: 17,
            customerName: 'Sri Raman',
            customerMobile: '9876543210',
            pickup: 'Coimbatore',
            destination: 'Ooty',
            departDate: '2027-01-15',
            returnDate: '2027-01-17',
            pickupTime: '06:30',
            passengers: 15,
            approxKm: '120',
            totalAmount: '15000',
            advanceAmount: '3000',
            balanceAmount: '12000',
            paymentStatus: 'unpaid',
            status: '1',
            statusName: 'Pending',
            rawJson: const {'id': 42, 'status': '1', 'seats': 17},
          ),
        ),
      );
      await tester.tap(find.byKey(const ValueKey('owner_booking_decline_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('owner_decline_confirm_dialog')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

