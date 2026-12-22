import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/login_screen/otp_verification_screen.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import '../helpers/test_helpers.dart';

void main() {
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
            'user_id': mockTestUserId,
            'cid': ApiConfig.cid,
            'comp_name': 'TRUE TRAVELS',
            'otp': '264915',
            'mobile': '8608205304',
            'device_id': '13',
            'f_token': mockTestToken,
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
      expect(authProvider.userId, '$mockTestUserId');
      expect(authProvider.cid, ApiConfig.cid);
      expect(authProvider.fToken, mockTestToken);
      expect(authProvider.isNewUser, isTrue);
      expect(authProvider.isAuthenticated, isFalse);

      // Secure storage must NOT be populated before Verify OTP succeeds
      final provisionalStored = await AuthStorageService.readVerifiedSession();
      expect(provisionalStored['user_id'], isNull);
      expect(provisionalStored['f_token'], isNull);
    },
  );
}
