import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import '../../helpers/test_helpers.dart';

void main() {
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
            'user_id': mockTestUserId,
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
        'auth_user_id': '$mockTestUserId',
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
}
