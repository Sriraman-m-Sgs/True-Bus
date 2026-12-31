import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/login_screen/otp_verification_screen.dart';
import 'package:true_travels/login_screen/role_selection_screen.dart';
import 'package:true_travels/owner_module/home/presentation/owner_home_screen.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../helpers/test_helpers.dart';

void main() {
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
      String? capturedContentType;
      Uri? capturedUrl;

      ApiWrapper.client = MockClient((request) async {
        capturedUrl = request.url;
        capturedContentType =
            request.headers['content-type'] ?? request.headers['Content-Type'];
        capturedBody = parseRequestFields(request);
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
      expect(
        capturedContentType,
        startsWith('multipart/form-data; boundary='),
      );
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
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 201,
              'cid': ApiConfig.cid,
              'mobile': fields['mobile'],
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
              'mobile': fields['mobile'],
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
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
            }),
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
        wrapWithProviders(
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
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'user_id': 202,
              'cid': ApiConfig.cid,
              'mobile': fields['mobile'],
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
              'mobile': fields['mobile'],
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
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
            }),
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
        wrapWithProviders(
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
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
        final mobile = fields['mobile'];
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
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
            }),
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
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
        final mobile = fields['mobile'];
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
          final cat = fields['cat'] ?? '';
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
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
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
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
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
              'cat': fields['cat'],
              'cat_name': fields['cat'] == '1' ? 'Owner' : 'Customer',
            }),
            200,
          );
        }
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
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
        wrapWithProviders(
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
        wrapWithProviders(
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

      await tester.enterText(
        find.byKey(const ValueKey('profile_full_name_field')),
        'Anitha Devi',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '641001',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(saveCallCount, 1);
      expect(find.text('Category save rejected'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(find.byType(HomeScreen), findsNothing);
      ScaffoldMessenger.of(
        tester.element(find.byType(EditProfileScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      failSave = false;
      await tester.ensureVisible(find.text('Done'));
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
        wrapWithProviders(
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
      ScaffoldMessenger.of(
        tester.element(find.byType(EditProfileScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      failSave = false;
      await tester.ensureVisible(find.text('Maybe Later'));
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
    'Existing Owner (cat: "1") and Customer (cat: "2") from Login API proceed directly to Home without RoleSelectionDialog after OTP',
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

      // 1. Existing Owner with cat: "1", cat_name: "Owner" on Login and empty category on OTP
      ApiWrapper.client = MockClient((request) async {
        final type = parseRequestFields(request)['type'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'led_id': 701,
              'user_id': 701,
              'cid': ApiConfig.cid,
              'mobile': '9876500091',
              'f_token': 'owner_login_cat_tok',
              'is_new_user': false,
              'cat': '1',
              'cat_name': 'Owner',
              'cus_type': '',
              'cus_type_name': '',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified',
            'user_id': 701,
            'cid': ApiConfig.cid,
            'mobile': '9876500091',
            'f_token': 'owner_login_cat_tok',
            'cus_type': '',
            'cus_type_name': '',
          }),
          200,
        );
      });

      final ownerAuth = AuthProvider();
      addTearDown(ownerAuth.dispose);
      expect(await ownerAuth.submitMobileNumber('9876500091'), 'otp');

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: ownerAuth,
            child: const MaterialApp(
              home: OtpVerificationScreen(phoneNumber: '+91 9876500091'),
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

      expect(ownerAuth.hasSavedCategory, isTrue);
      expect(ownerAuth.selectedCategoryValue, '1');
      expect(ownerAuth.selectedRole, UserRole.owner);
      expect(find.byType(RoleSelectionDialog), findsNothing);
      expect(find.byType(OwnerHomeScreen), findsOneWidget);

      await ownerAuth.logout();
      FlutterSecureStorage.setMockInitialValues({});

      // 2. Existing Customer with cat: "2", cat_name: "Customer" on Login -> HomeScreen directly
      ApiWrapper.client = MockClient((request) async {
        final type = parseRequestFields(request)['type'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Allow to next page',
              'led_id': 702,
              'user_id': 702,
              'cid': ApiConfig.cid,
              'mobile': '9876500092',
              'f_token': 'cust_login_cat_tok',
              'is_new_user': false,
              'cat': '2',
              'cat_name': 'Customer',
              'cus_type': '',
              'cus_type_name': '',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'OTP verified',
            'user_id': 702,
            'cid': ApiConfig.cid,
            'mobile': '9876500092',
            'f_token': 'cust_login_cat_tok',
            'cus_type': '',
            'cus_type_name': '',
          }),
          200,
        );
      });

      final customerAuth = AuthProvider();
      addTearDown(customerAuth.dispose);
      expect(await customerAuth.submitMobileNumber('9876500092'), 'otp');

      await tester.pumpWidget(
        wrapWithProviders(
          ChangeNotifierProvider<AuthProvider>.value(
            value: customerAuth,
            child: MaterialApp(
              key: UniqueKey(),
              home: const OtpVerificationScreen(phoneNumber: '+91 9876500092'),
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

      expect(customerAuth.hasSavedCategory, isTrue);
      expect(customerAuth.selectedCategoryValue, '2');
      expect(customerAuth.selectedRole, UserRole.traveller);
      expect(find.byType(RoleSelectionDialog), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  test(
    'OTP category overrides Login category, role fallback works when numeric fields are empty, and conflicting role never overrides numeric category',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('13');

      addTearDown(() {
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Login returns cat="2" (Customer), OTP overrides with cat="1" (Owner) & conflicting role="customer" -> Owner wins without role override
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 801,
              'cid': ApiConfig.cid,
              'mobile': '9876500101',
              'f_token': 'tok_801_login',
              'cat': 2,
              'cat_name': 'Customer',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'user_id': 801,
            'cid': ApiConfig.cid,
            'mobile': '9876500101',
            'f_token': 'tok_801_verified',
            'cus_type': '',
            'cus_type_name': '',
            'cat': 1,
            'cat_name': 'Owner',
            'role': 'customer',
          }),
          200,
        );
      });

      final authOtpPriority = AuthProvider();
      addTearDown(authOtpPriority.dispose);
      expect(await authOtpPriority.submitMobileNumber('9876500101'), 'otp');
      expect(
        await authOtpPriority.verifyOtp('9876500101', otpOverride: '123456'),
        isTrue,
      );
      expect(authOtpPriority.selectedCategoryValue, '1');
      expect(authOtpPriority.selectedCategoryName, 'Owner');
      expect(authOtpPriority.selectedRole, UserRole.owner);

      // 2. OTP numeric category (cus_type: "2") conflicts with role: "owner" -> numeric cus_type wins
      FlutterSecureStorage.setMockInitialValues({});
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 802,
              'cid': ApiConfig.cid,
              'mobile': '9876500102',
              'f_token': 'tok_802_login',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'user_id': 802,
            'cid': ApiConfig.cid,
            'mobile': '9876500102',
            'f_token': 'tok_802_verified',
            'cus_type': '2',
            'cus_type_name': 'Customer',
            'role': 'owner',
          }),
          200,
        );
      });

      final authNumericWins = AuthProvider();
      addTearDown(authNumericWins.dispose);
      expect(await authNumericWins.submitMobileNumber('9876500102'), 'otp');
      expect(
        await authNumericWins.verifyOtp('9876500102', otpOverride: '123456'),
        isTrue,
      );
      expect(authNumericWins.selectedCategoryValue, '2');
      expect(authNumericWins.selectedRole, UserRole.traveller);

      // 3. Empty numeric category fields use role fallback (customer -> 2)
      FlutterSecureStorage.setMockInitialValues({});
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 803,
              'cid': ApiConfig.cid,
              'mobile': '9876500103',
              'f_token': 'tok_803_login',
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'error': false,
            'user_id': 803,
            'cid': ApiConfig.cid,
            'mobile': '9876500103',
            'f_token': 'tok_803_verified',
            'cus_type': '',
            'cus_type_name': '',
            'cat': '',
            'cat_name': '',
            'role': 'Customer',
          }),
          200,
        );
      });

      final authRoleFallback = AuthProvider();
      addTearDown(authRoleFallback.dispose);
      expect(await authRoleFallback.submitMobileNumber('9876500103'), 'otp');
      expect(
        await authRoleFallback.verifyOtp('9876500103', otpOverride: '123456'),
        isTrue,
      );
      expect(authRoleFallback.selectedCategoryValue, '2');
      expect(authRoleFallback.selectedCategoryName, 'Customer');
      expect(authRoleFallback.selectedRole, UserRole.traveller);
      expect(authRoleFallback.hasSavedCategory, isTrue);
    },
  );

  testWidgets(
    'Category API 2503 handles empty list safely, verifies multipart/form-data save payload, prevents duplicate concurrent saves, and leaves state clean on failure',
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

      // 1. Empty Category List API (error: false, data: []) -> UI handles safely with Retry/Use Default
      String? listContentType;
      Map<String, String>? listFields;
      ApiWrapper.client = MockClient((request) async {
        listContentType =
            request.headers['content-type'] ?? request.headers['Content-Type'];
        listFields = parseRequestFields(request);
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category list',
            'data': <dynamic>[],
          }),
          200,
        );
      });

      final emptyListAuth = AuthProvider();
      addTearDown(emptyListAuth.dispose);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: emptyListAuth,
          child: const MaterialApp(
            home: RoleSelectionScreen(phoneNumber: '+91 9876500110'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(listContentType, startsWith('multipart/form-data; boundary='));
      expect(listFields, {
        'cid': ApiConfig.cid,
        'action': 'list',
        'type': '2503',
        'ln': '23',
        'lt': '32',
        'device_id': '44',
      });
      expect(emptyListAuth.categories, isEmpty);
      expect(find.text('No categories available right now.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);

      // 2. Concurrent/repeated save taps deduplicate cleanly and failed save does not falsely persist
      final Completer<http.Response> saveCompleter = Completer<http.Response>();
      int saveCallCount = 0;
      String? saveContentType;
      Map<String, String>? saveFields;

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        final type = fields['type'];
        final action = fields['action'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 910,
              'cid': ApiConfig.cid,
              'mobile': '9876500111',
              'f_token': 'verified_save_tok_910',
              'is_new_user': true,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 910,
              'cid': ApiConfig.cid,
              'mobile': '9876500111',
              'f_token': 'verified_save_tok_910',
            }),
            200,
          );
        }
        if (type == '2503' && action == 'save') {
          saveCallCount++;
          saveContentType = request.headers['content-type'] ??
              request.headers['Content-Type'];
          saveFields = fields;
          return saveCompleter.future;
        }
        if (type == '2507') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Pincode found',
              'data': {
                'pincode': '641001',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'state': 'Tamil Nadu',
                'city_raw': 'COIMBATORE',
                'state_raw': 'TAMIL NADU',
                'areas': ['Coimbatore HO', 'Coimbatore Bazaar SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 501,
                'user_id': 501,
                'cid': ApiConfig.cid,
                'mobile': '9876500070',
                'name': fields['name'] ?? 'Anitha Devi',
                'email': '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': 'Coimbatore',
                'address': '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': '',
                'profile_image': '',
                'image_url': '',
                'cat': '2',
                'cat_name': 'Customer',
                'cus_type': '2',
                'cus_type_name': 'Customer',
                'role': 'customer',
                'coins_balance': 100,
                'expiry_date': '2027-03-28 10:00:11',
                'days_left': 90,
                'coins_expired': false,
                'profile_percent': 83,
                'profile_done': true,
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      final auth = AuthProvider();
      addTearDown(auth.dispose);
      expect(await auth.submitMobileNumber('9876500111'), 'otp');
      expect(await auth.verifyOtp('9876500111', otpOverride: '123456'), isTrue);
      auth.selectCategory(const CategoryItem(value: '2', name: 'Customer'));

      // Fire two rapid concurrent save calls -> second returns false synchronously, only 1 HTTP call made
      final Future<bool> firstSave = auth.saveSelectedCategory();
      final Future<bool> duplicateSave = auth.saveSelectedCategory();
      expect(await duplicateSave, isFalse);

      // Fail the first save request (even with cat/cus_type present alongside error: true) -> storage & confirmed state stay untouched
      saveCompleter.complete(
        http.Response(
          jsonEncode({
            'error': true,
            'error_msg': 'Unable to save selected category',
            'cat': '2',
            'cat_name': 'Customer',
            'cus_type': '2',
            'cus_type_name': 'Customer',
          }),
          200,
        ),
      );
      expect(await firstSave, isFalse);
      expect(saveCallCount, 1);
      expect(saveContentType, startsWith('multipart/form-data; boundary='));
      expect(saveFields, {
        'cid': ApiConfig.cid,
        'action': 'save',
        'type': '2503',
        'ln': '23',
        'lt': '32',
        'device_id': '44',
        'mobile': '9876500111',
        'token': 'verified_save_tok_910',
        'cat': '2',
      });
      expect(auth.categoryErrorMessage, 'Unable to save selected category');
      expect(
        await AuthStorageService.readSavedCategoryForAccount(
          mobile: '9876500111',
          userId: '910',
        ),
        isNull,
      );
      final beforeSuccessStored =
          await AuthStorageService.readVerifiedSession();
      expect(beforeSuccessStored['cus_type'], isNull);

      // 3. Successful Postman-verified save updates AuthProvider + secure storage with confirmed cus_type/cat
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        saveContentType =
            request.headers['content-type'] ?? request.headers['Content-Type'];
        saveFields = fields;
        return http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Category saved',
            'cat': '2',
            'cat_name': 'Customer',
            'cus_type': '2',
            'cus_type_name': 'Customer',
          }),
          200,
        );
      });

      expect(await auth.saveSelectedCategory(), isTrue);
      expect(saveContentType, startsWith('multipart/form-data; boundary='));
      expect(saveFields!['cat'], '2');
      expect(auth.selectedCategoryValue, '2');
      expect(auth.selectedCategoryName, 'Customer');
      expect(auth.selectedRole, UserRole.traveller);
      expect(auth.hasSavedCategory, isTrue);

      final persistedSession = await AuthStorageService.readVerifiedSession();
      expect(persistedSession['cus_type'], '2');
      expect(persistedSession['cus_type_name'], 'Customer');
      final persistedAccount =
          await AuthStorageService.readSavedCategoryForAccount(
        mobile: '9876500111',
        userId: '910',
      );
      expect(persistedAccount?['cus_type'], '2');
      expect(persistedAccount?['cus_type_name'], 'Customer');
    },
  );
}
