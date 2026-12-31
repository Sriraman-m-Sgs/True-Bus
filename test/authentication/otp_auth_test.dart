import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/login_screen/otp_verification_screen.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/login_screen/splash_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../helpers/test_helpers.dart';
import '../helpers/mock_services.dart';

void main() {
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
        'user_id': mockTestUserId,
        'cid': ApiConfig.cid,
        'f_token': 'sample_token',
        'is_new_user': true,
      });
      expect(auth.userId, '$mockTestUserId');
      expect(auth.cid, ApiConfig.cid);
      expect(auth.fToken, 'sample_token');
      expect(auth.isNewUser, isTrue);

      // Developer bypass number is removed and treated like any normal API submission
      ApiWrapper.client = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': true, 'error_msg': 'Validation required'}),
          200,
        ),
      );
      final bypassOutcome = await auth.submitMobileNumber('8888888888');
      expect(bypassOutcome, isNull);
      expect(auth.errorMessage, 'Validation required');
      ApiWrapper.resetClient();
    },
  );

  test('AuthProvider preserves referral state while omitting referral_code from request body, surfaces backend errors, and handles invalid HTTP/JSON', () async {
    FlutterSecureStorage.setMockInitialValues({});
    DeviceInfoService.setTestDeviceId('13');
    Map<String, String>? capturedBody;

    ApiWrapper.client = MockClient((request) async {
      capturedBody = parseRequestFields(request);
      return http.Response(
        jsonEncode({'error': true, 'error_msg': 'Invalid mobile request'}),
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
    expect(capturedBody?.containsKey('referral_code'), isFalse);
    expect(auth.hasReferralCode, isTrue);
    expect(auth.referralCode, 'TL101935');
    expect(auth.errorMessage, 'Invalid mobile request');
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
          'user_id': mockTestUserId,
          'cid': ApiConfig.cid,
          'comp_name': 'TRUE TRAVELS',
          'otp': '264915',
          'mobile': '8608205304',
          'device_id': '13',
          'f_token': mockTestToken,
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
      expect(parseRequestFields(request)['type'], '2501');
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
      verifyContentType = request.headers['content-type'] ??
          request.headers['Content-Type'];
      verifyBody = parseRequestFields(request);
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
          'user_id': mockTestUserId,
          'cid': ApiConfig.cid,
          'comp_name': 'TRUE TRAVELS',
          'mobile': '8608205304',
          'name': '',
          'profile_image': '',
          'cus_type': '',
          'cus_type_name': '',
          'referral_code': 'TB0002',
          'f_token': mockTestToken,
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
    expect(verifyContentType, startsWith('multipart/form-data; boundary='));
    expect(verifyBody, {
      'cid': ApiConfig.cid,
      'mobile': '8608205304',
      'otp': '264915',
      'token': mockTestToken,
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
    expect(verifiedStored['user_id'], '$mockTestUserId');
    expect(verifiedStored['cid'], ApiConfig.cid);
    expect(verifiedStored['mobile'], '8608205304');
    expect(verifiedStored['f_token'], mockTestToken);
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
        'user_id': mockTestUserId,
        'cid': ApiConfig.cid,
        'f_token': mockTestToken,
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
        expect(parseRequestFields(request)['type'], '2501');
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
        expect(parseRequestFields(request)['type'], '2501');
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified successfully',
            'user_id': mockTestUserId,
            'cid': ApiConfig.cid,
            'comp_name': 'TRUE TRAVELS',
            'mobile': '8608205304',
            'f_token': mockTestToken,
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
      DeviceInfoService.setTestDeviceId('splash_traveller_dev');
      ApiWrapper.client = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': false, 'count': 0, 'data': []}),
          200,
        ),
      );
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(wrapWithProviders(const MaterialApp(home: SplashScreen())));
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
      DeviceInfoService.setTestDeviceId('splash_owner_dev');
      ApiWrapper.client = MockClient(
        (_) async => http.Response(
          jsonEncode({'error': false, 'count': 0, 'data': []}),
          200,
        ),
      );
      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(wrapWithProviders(const MaterialApp(home: SplashScreen())));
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
        final type = parseRequestFields(request)['type'];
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
        wrapWithProviders(const MaterialApp(home: SplashScreen())),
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
        if (parseRequestFields(request)['type'] == '2500') {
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
      AuthStorageService.setStorage(const ThrowingSecureStorage());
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

      // 3. Test missing/invalid f_token in storage fails session restore cleanly
      FlutterSecureStorage.setMockInitialValues({
        'auth_user_id': '101',
        'auth_mobile': '8072835244',
        'auth_f_token': '',
      });
      expect(await auth.restoreSession(), isFalse);
      expect(auth.isAuthenticated, isFalse);
    },
  );

  test(
    'Login led_id and valid user_id fallback handle invalid or empty IDs without overwriting stored credentials',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      final auth = AuthProvider();
      addTearDown(() {
        auth.dispose();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      // Login returns invalid user_id (0) with valid led_id (512); Verify OTP returns empty user_id -> falls back to led_id 512
      ApiWrapper.client = MockClient((request) async {
        if (parseRequestFields(request)['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'led_id': 512,
              'user_id': 0,
              'cid': ApiConfig.cid,
              'mobile': '9876501111',
              'f_token': 'tok_led_512',
              'is_new_user': false,
              'cat': 2,
              'cat_name': 'Customer',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified',
            'user_id': 0,
            'cid': ApiConfig.cid,
            'mobile': '9876501111',
            'f_token': 'tok_led_512',
          }),
          200,
        );
      });

      expect(await auth.submitMobileNumber('9876501111'), 'otp');
      expect(auth.ledId, 512);
      expect(auth.userId, '512');
      expect(await auth.verifyOtp('9876501111', otpOverride: '123456'), isTrue);
      expect(auth.userId, '512');
      expect(await AuthStorageService.getUserId(), '512');

      // Saving a subsequent OTP response with invalid user_id (0 / empty) must NOT overwrite stored ID '512'
      await AuthStorageService.saveVerifiedSession(
        VerifyOtpResponseModel.fromJson(const {'error': false, 'user_id': 0}),
        isNewUser: false,
      );
      expect(await AuthStorageService.getUserId(), '512');

      await AuthStorageService.saveVerifiedSession(
        VerifyOtpResponseModel.fromJson(const {'error': false, 'user_id': -5}),
        isNewUser: false,
      );
      expect(await AuthStorageService.getUserId(), '512');
    },
  );

  test(
    'OTP API 2501 supports led_id fallback, token replacement, whitespace token rejection, and profile hydration',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      final auth = AuthProvider();
      addTearDown(() {
        auth.dispose();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        UserProfileService.reset();
        FlutterSecureStorage.setMockInitialValues({});
      });

      final List<String?> capturedTokens = [];
      final List<String?> capturedContentTypes = [];

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        capturedContentTypes.add(
          request.headers['content-type'] ?? request.headers['Content-Type'],
        );
        if (fields['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'led_id': 900,
              'user_id': 901,
              'cid': ApiConfig.cid,
              'mobile': '9876502222',
              'f_token': 'provisional_login_tok',
              'is_new_user': false,
            }),
            200,
          );
        }
        capturedTokens.add(fields['token']);
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified successfully',
            'led_id': 615,
            'user_id': 0,
            'cid': ApiConfig.cid,
            'mobile': '9876502222',
            'name': 'Deepak Raj',
            'email': 'deepak@truebus.in',
            'city': 'Coimbatore',
            'location': 'RS Puram',
            'cus_type': '',
            'cus_type_name': '',
            'role': 'owner',
            'f_token': '  verified_otp_token_615  ',
            'welcome_bonus_given': true,
            'welcome_coins': 50,
            'validity_days': 30,
            'coins_balance': 50,
            'expiry_date': '2027-06-01 00:00:00',
            'days_left': 30,
          }),
          200,
        );
      });

      expect(await auth.submitMobileNumber('9876502222'), 'otp');
      expect(await auth.verifyOtp('9876502222', otpOverride: '123456'), isTrue);

      // Sent multipart/form-data on both 2500 & 2501 with provisional token sent as OTP token
      expect(
        capturedContentTypes,
        everyElement(startsWith('multipart/form-data; boundary=')),
      );
      expect(capturedTokens.single, 'provisional_login_tok');

      // Verified trimmed f_token replaces provisional login token
      expect(auth.fToken, 'verified_otp_token_615');
      expect(await AuthStorageService.getToken(), 'verified_otp_token_615');

      // OTP led_id fallback (615) beats Login user_id (901) when OTP user_id is 0
      expect(auth.ledId, 615);
      expect(auth.userId, '615');
      expect(await AuthStorageService.getUserId(), '615');

      // Role fallback when numeric category fields are empty
      expect(auth.selectedCategoryValue, '1');
      expect(auth.selectedCategoryName, 'Owner');
      expect(auth.selectedRole, UserRole.owner);

      // Email, city, and location exposed & hydrated into UserProfileService + AuthStorageService
      expect(auth.email, 'deepak@truebus.in');
      expect(auth.city, 'Coimbatore');
      expect(auth.location, 'RS Puram');
      expect(UserProfileService.profile.value.email, 'deepak@truebus.in');
      expect(UserProfileService.profile.value.location, 'RS Puram');
      final stored = await AuthStorageService.readVerifiedSession();
      expect(stored['email'], 'deepak@truebus.in');
      expect(stored['location'], 'RS Puram');

      // Whitespace-only token is rejected by verifyLoginOtp and does not overwrite stored token
      await expectLater(
        () => AuthApiService.verifyLoginOtp(
          cid: ApiConfig.cid,
          mobile: '9876502222',
          enteredOtp: '123456',
          fToken: '   ',
        ),
        throwsA(isA<UnauthorizedApiException>()),
      );
      await AuthStorageService.saveVerifiedSession(
        VerifyOtpResponseModel.fromJson(const {
          'error': false,
          'f_token': '   ',
          'user_id': '',
        }),
        isNewUser: false,
      );
      expect(await AuthStorageService.getToken(), 'verified_otp_token_615');
      expect(await AuthStorageService.getUserId(), '615');
    },
  );

  group('Phase 3 – OTP Resend via API 2500', () {
    test(
      'AuthProvider.resendOtp enforces cooldown & duplicate-tap guard, reuses exact API 2500 params, updates or preserves f_token safely, and feeds latest token into API 2501',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('resend_dev_13');

        final List<Map<String, String>> capturedBodies = [];
        Completer<http.Response>? pendingResend;
        bool nextResendErrorFlag = false;
        String nextResendToken = '';
        String nextVerifySeenToken = '';

        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          capturedBodies.add(fields);
          if (fields['type'] == '2500') {
            if (pendingResend != null) {
              return pendingResend.future;
            }
            if (nextResendErrorFlag) {
              return http.Response(
                jsonEncode({
                  'error': true,
                  'error_msg': 'Please wait before requesting another OTP.',
                }),
                200,
              );
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Allow to next page',
                'user_id': 9001,
                'cid': ApiConfig.cid,
                'otp': '654321',
                'mobile': '8608205304',
                'device_id': 'resend_dev_13',
                'f_token': nextResendToken,
                'app_signature': ApiConfig.appSignature,
                'is_new_user': true,
                's_type': '1',
                'wa_sent': null,
              }),
              200,
            );
          }
          if (fields['type'] == '2501') {
            nextVerifySeenToken = fields['token'] ?? '';
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Verified',
                'user_id': 9001,
                'cid': ApiConfig.cid,
                'mobile': '8608205304',
                'f_token': fields['token'] ?? '',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        final auth = AuthProvider();
        addTearDown(() {
          auth.dispose();
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        // 1. Initial OTP login populates initial_tok_1 and identical API 2500 params
        nextResendToken = 'initial_tok_1';
        expect(await auth.submitMobileNumber('8608205304'), 'otp');
        expect(auth.fToken, 'initial_tok_1');
        final initialParams = Map<String, String>.from(capturedBodies.first);

        // 2. Default 30s initial OTP countdown blocks premature resend with zero HTTP requests
        expect(AuthProvider.otpCountdownSeconds, 30);
        auth.startOtpSession();
        expect(auth.secondsRemaining, 30);
        expect(auth.isResendEnabled, isFalse);
        expect(await auth.resendOtp('+91 8608205304'), isFalse);
        expect(capturedBodies, hasLength(1));

        // 3. Cooldown expired + failed resend (error: true) preserves OTP, token, and keeps cooldown at 0
        auth.startCountdown(seconds: 0);
        auth.setOtp('1234');
        nextResendErrorFlag = true;
        expect(await auth.resendOtp('+91 8608205304'), isFalse);
        expect(auth.otp, '1234');
        expect(auth.fToken, 'initial_tok_1');
        expect(auth.secondsRemaining, 0);
        expect(auth.errorMessage, 'Please wait before requesting another OTP.');
        nextResendErrorFlag = false;

        // 4. Resend omits f_token -> preserves initial_tok_1, clears OTP, restarts 30s countdown, and exact same 2500 params are sent
        nextResendToken = '';
        expect(await auth.resendOtp('+91 8608205304'), isTrue);
        expect(capturedBodies.last, equals(initialParams));
        expect(auth.otp, '');
        expect(auth.fToken, 'initial_tok_1');
        expect(auth.secondsRemaining, 30);
        expect((await AuthStorageService.readVerifiedSession())['f_token'], isNull);

        // 5. Duplicate concurrent requests while in-flight are blocked; returned new f_token replaces old token
        auth.startCountdown(seconds: 0);
        pendingResend = Completer<http.Response>();
        final callsBeforeConcurrent = capturedBodies.length;
        final f1 = auth.resendOtp('+91 8608205304');
        expect(auth.isResendingOtp, isTrue);
        final f2 = auth.resendOtp('+91 8608205304');
        expect(await f2, isFalse);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(capturedBodies.length, callsBeforeConcurrent + 1);

        pendingResend.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 9001,
              'cid': ApiConfig.cid,
              'mobile': '8608205304',
              'f_token': 'rotated_tok_2',
              's_type': '1',
            }),
            200,
          ),
        );
        pendingResend = null;
        expect(await f1, isTrue);
        expect(auth.isResendingOtp, isFalse);
        expect(auth.fToken, 'rotated_tok_2');
        expect(auth.secondsRemaining, 30);
        expect(auth.isAuthenticated, isFalse);

        // 6. API 2501 uses the latest rotated_tok_2 after successful resend
        expect(
          await auth.verifyOtp('8608205304', otpOverride: '654321'),
          isTrue,
        );
        expect(nextVerifySeenToken, 'rotated_tok_2');
        expect(await AuthStorageService.getToken(), 'rotated_tok_2');
      },
    );

    test(
      'AuthProvider.resendOtp handles network, timeout, HTTP 500, and empty responses safely without restarting cooldown',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('resend_err_dev');

        final auth = AuthProvider();
        addTearDown(() {
          auth.dispose();
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
        });

        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': false,
              'user_id': 1,
              'cid': ApiConfig.cid,
              'mobile': '8608205304',
              'f_token': 'tok_init',
            }),
            200,
          ),
        );
        expect(await auth.submitMobileNumber('8608205304'), 'otp');
        auth.startCountdown(seconds: 0);
        auth.setOtp('1122');

        // SocketException
        ApiWrapper.client = MockClient(
          (_) async => throw const SocketException('No network'),
        );
        expect(await auth.resendOtp('8608205304'), isFalse);
        expect(
          auth.errorMessage,
          'No internet connection. Please check your network and try again.',
        );
        expect(auth.otp, '1122');
        expect(auth.secondsRemaining, 0);

        // TimeoutException
        ApiWrapper.client = MockClient(
          (_) async => throw TimeoutException('Request timed out'),
        );
        expect(await auth.resendOtp('8608205304'), isFalse);
        expect(
          auth.errorMessage,
          'Request timed out. Please check your connection and try again.',
        );
        expect(auth.secondsRemaining, 0);

        // HTTP 500
        ApiWrapper.client = MockClient((_) async => http.Response('err', 500));
        expect(await auth.resendOtp('8608205304'), isFalse);
        expect(auth.errorMessage, 'Unable to complete login request (HTTP 500).');
        expect(auth.secondsRemaining, 0);

        // Empty body
        ApiWrapper.client = MockClient((_) async => http.Response('', 200));
        expect(await auth.resendOtp('8608205304'), isFalse);
        expect(
          auth.errorMessage,
          'Invalid response received from server. Please try again.',
        );
        expect(auth.secondsRemaining, 0);
      },
    );

    testWidgets(
      'OtpVerificationScreen shows 30s initial countdown, enables Resend OTP after completion, shows resend loading state, prevents duplicate taps, keeps OTP on failure, and restarts 30s countdown on success',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('resend_ui_dev');

        int calls2500 = 0;
        Completer<http.Response>? resendGate;
        bool failNextResend = true;

        ApiWrapper.client = MockClient((request) async {
          final fields = parseRequestFields(request);
          if (fields['type'] == '2500') {
            calls2500++;
            if (resendGate != null) {
              return resendGate.future;
            }
            if (failNextResend) {
              return http.Response(
                jsonEncode({'error': true, 'error_msg': 'Resend limit reached'}),
                200,
              );
            }
          }
          return http.Response('{}', 200);
        });

        final auth = AuthProvider();
        auth.setMobileNumber('8608205304');
        auth.setAuthResponse({
          'user_id': 9001,
          'cid': ApiConfig.cid,
          'f_token': 'tok_v1',
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: auth,
            child: const MaterialApp(
              home: OtpVerificationScreen(phoneNumber: '+91 8608205304'),
            ),
          ),
        );
        await tester.pump();

        // Cooldown is initially active (00:30) and Resend OTP is disabled
        expect(auth.secondsRemaining, 30);
        expect(
          find.byKey(const ValueKey('otp_resend_countdown_text')),
          findsOneWidget,
        );
        expect(find.text('Resend in 00:30'), findsOneWidget);
        expect(find.byKey(const ValueKey('otp_resend_button')), findsNothing);

        // After 29 seconds, cooldown is still active at 00:01
        await tester.pump(const Duration(seconds: 29));
        expect(auth.secondsRemaining, 1);
        expect(find.text('Resend in 00:01'), findsOneWidget);
        expect(find.byKey(const ValueKey('otp_resend_button')), findsNothing);

        // After full 30 seconds, countdown completes and Resend OTP button is available
        await tester.pump(const Duration(seconds: 1));
        expect(auth.secondsRemaining, 0);
        expect(
          find.byKey(const ValueKey('otp_resend_countdown_text')),
          findsNothing,
        );
        expect(find.byKey(const ValueKey('otp_resend_button')), findsOneWidget);
        expect(find.text('Resend OTP'), findsOneWidget);
        await tester.enterText(find.byType(TextField), '123');
        await tester.pump();
        expect(auth.otp, '123');

        // 1. Tap Resend OTP -> API error keeps OTP intact, keeps countdown at 0, shows error
        await tester.ensureVisible(
          find.byKey(const ValueKey('otp_resend_button')),
        );
        await tester.tap(find.byKey(const ValueKey('otp_resend_button')));
        await tester.pump();
        expect(calls2500, 1);
        expect(auth.otp, '123');
        expect(find.text('Resend limit reached'), findsWidgets);
        expect(find.byKey(const ValueKey('otp_resend_button')), findsOneWidget);

        // 2. Tap Resend OTP in-flight -> shows loading spinner and ignores duplicate tap
        failNextResend = false;
        resendGate = Completer<http.Response>();
        await tester.tap(find.byKey(const ValueKey('otp_resend_button')));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('otp_resend_loading_indicator')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('otp_resend_button')), findsNothing);

        // Complete resend with new f_token -> clears OTP, restarts 30s countdown, updates token
        resendGate.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 9001,
              'cid': ApiConfig.cid,
              'mobile': '8608205304',
              'f_token': 'tok_v2',
              's_type': '1',
            }),
            200,
          ),
        );
        resendGate = null;
        await tester.pump();

        expect(calls2500, 2);
        expect(auth.otp, '');
        expect(auth.fToken, 'tok_v2');
        expect(auth.secondsRemaining, 30);
        expect(
          find.byKey(const ValueKey('otp_resend_countdown_text')),
          findsOneWidget,
        );
        expect(find.text('Resend in 00:30'), findsOneWidget);
        expect(find.byKey(const ValueKey('otp_resend_button')), findsNothing);
        expect(
          find.text('New 6-digit verification code sent!'),
          findsOneWidget,
        );
      },
    );
  });
}
