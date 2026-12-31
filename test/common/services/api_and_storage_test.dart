import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/models/category_save_response_model.dart';
import 'package:true_travels/features/auth/models/login_response_model.dart';
import 'package:true_travels/features/auth/models/logout_response_model.dart';
import 'package:true_travels/features/auth/models/verify_otp_response_model.dart';
import 'package:true_travels/features/profile/models/pincode_lookup_response_model.dart';
import 'package:true_travels/features/profile/models/profile_save_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_session_coordinator.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_logger.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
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
        final fields = parseRequestFields(request);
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
      expect(
        await auth1.verifyOtp('9876511111', otpOverride: '123456'),
        isTrue,
      );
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
        await restoredAuth.saveSelectedCategory(
          fallbackPhone: '+91 9876511111',
        ),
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
      expect(
        await auth2.verifyOtp('9876522222', otpOverride: '654321'),
        isTrue,
      );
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
      expect(
        joinedSuccessLog,
        contains('[API REQUEST] Login API (type: 2500)'),
      );
      expect(joinedSuccessLog, contains('Method   : POST'));
      expect(joinedSuccessLog, contains('https://true-bus.in/ai/api/m_api/'));
      expect(
        joinedSuccessLog,
        contains('[API RESPONSE] Login API (type: 2500)'),
      );
      expect(joinedSuccessLog, contains('Status   : 200 (SUCCESS)'));
      expect(joinedSuccessLog, contains('Chunk test item 29'));
      expect(ApiConfig.enableOtpDebugLogging, isFalse);
      expect(joinedSuccessLog, isNot(contains('secret_session_tok_91')));
      expect(joinedSuccessLog, isNot(contains('998877')));
      expect(joinedSuccessLog, contains('"otp": "***"'));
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
      final sanitized =
          ApiLogger.sanitize({
                'token': 'raw_tok',
                'f_token': 'raw_ftok',
                'otp': '123456',
                'password': 'pw',
                'nested': {
                  'authorization': 'Bearer xyz',
                  'document_data': 'pdf_bytes',
                },
              })
              as Map<String, dynamic>;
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
      expect(
        loginEnabledLog,
        contains('[API RESPONSE] Login API (type: 2500)'),
      );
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
      final releaseSanitized =
          ApiLogger.sanitize({
                'otp': '543210',
                'f_token': 'login_secret_token_77',
              }, allowOtp: true)
              as Map<String, dynamic>;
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
      final Map<String, String?> capturedContentTypes = {};
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        capturedBodies.add(fields);
        final type = fields['type'];
        capturedContentTypes['$type'] =
            request.headers['content-type'] ?? request.headers['Content-Type'];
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
        if (type == '2503' && fields['action'] == 'save') {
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
      final otpResp = await auth.verifyOtp('9876543210', otpOverride: '123456');
      expect(otpResp, isTrue);
      expect(await AuthStorageService.getCid(), 'user_session_cid_999');
      expect(await AuthStorageService.getUserId(), '9001');
      expect(await AuthStorageService.getToken(), 'verified_session_token');
      expect(
        capturedContentTypes['2500'],
        startsWith('multipart/form-data; boundary='),
      );
      expect(
        capturedContentTypes['2501'],
        startsWith('multipart/form-data; boundary='),
      );

      // 3. Authenticated API request uses user's stored session CID and token
      final saveResp = await AuthApiService.saveCategory(categoryId: '1');
      expect(saveResp.error, isFalse);
      expect(
        capturedContentTypes['2503'],
        startsWith('multipart/form-data; boundary='),
      );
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
        lastBody = parseRequestFields(request);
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
    'LoginResponseModel parses led_id, cat, and cat_name safely for string, numeric, null, and empty values',
    () {
      final numericModel = LoginResponseModel.fromJson(const {
        'error': false,
        'error_msg': 'Allow to next page',
        'led_id': 405,
        'user_id': 405,
        'cid': '77773333',
        'mobile': '9876543210',
        'f_token': 'tok_405',
        'is_new_user': false,
        'cat': 1,
        'cat_name': 'Owner',
        'cus_type': '',
        'cus_type_name': '',
      });
      expect(numericModel.ledId, 405);
      expect(numericModel.userId, 405);
      expect(numericModel.cat, '1');
      expect(numericModel.catName, 'Owner');
      expect(numericModel.rawJson['led_id'], 405);

      final stringModel = LoginResponseModel.fromJson(const {
        'error': false,
        'error_msg': 'Allow to next page',
        'led_id': '809',
        'user_id': '910',
        'cid': '77773333',
        'mobile': '9876543211',
        'f_token': 'tok_910',
        'is_new_user': true,
        'cat': ' 2 ',
        'cat_name': ' Customer ',
      });
      expect(stringModel.ledId, 809);
      expect(stringModel.userId, 910);
      expect(stringModel.cat, '2');
      expect(stringModel.catName, 'Customer');

      final nullEmptyModel = LoginResponseModel.fromJson(const {
        'error': false,
        'error_msg': null,
        'led_id': null,
        'user_id': '',
        'cat': null,
        'cat_name': '',
        'cus_type': null,
        'cus_type_name': null,
      });
      expect(nullEmptyModel.ledId, isNull);
      expect(nullEmptyModel.userId, isNull);
      expect(nullEmptyModel.cat, '');
      expect(nullEmptyModel.catName, '');
      expect(nullEmptyModel.cusType, '');
      expect(nullEmptyModel.cusTypeName, '');
    },
  );

  test(
    'VerifyOtpResponseModel parses all Postman and newly documented fields cleanly for numeric, string, null, and empty values',
    () {
      final numericAndStrings = VerifyOtpResponseModel.fromJson(const {
        'error': false,
        'error_msg': ' OTP verified ',
        'led_id': 612,
        'user_id': '712',
        'cid': ' 77773333 ',
        'comp_name': ' TRUE TRAVELS ',
        'mobile': ' 9876543210 ',
        'name': ' Priya Nair ',
        'profile_image': ' https://example.com/p.png ',
        'email': ' priya@truebus.in ',
        'city': ' Chennai ',
        'location': ' Adyar ',
        'cus_type': '2',
        'cus_type_name': ' Customer ',
        'cat': 2,
        'cat_name': ' Customer ',
        'role': ' customer ',
        'referral_code': ' TB0009 ',
        'f_token': ' verified_tok_712 ',
        'welcome_bonus_given': 1,
        'welcome_coins': '100',
        'validity_days': 90,
        'coins_balance': '150',
        'expiry_date': '2027-06-01 00:00:00',
        'days_left': '88',
        'coins_expired': false,
      });

      expect(numericAndStrings.error, isFalse);
      expect(numericAndStrings.errorMsg, 'OTP verified');
      expect(numericAndStrings.ledId, 612);
      expect(numericAndStrings.userId, 712);
      expect(numericAndStrings.cid, '77773333');
      expect(numericAndStrings.name, 'Priya Nair');
      expect(numericAndStrings.email, 'priya@truebus.in');
      expect(numericAndStrings.city, 'Chennai');
      expect(numericAndStrings.location, 'Adyar');
      expect(numericAndStrings.cusType, '2');
      expect(numericAndStrings.cusTypeName, 'Customer');
      expect(numericAndStrings.cat, '2');
      expect(numericAndStrings.catName, 'Customer');
      expect(numericAndStrings.role, 'customer');
      expect(numericAndStrings.fToken, 'verified_tok_712');
      expect(numericAndStrings.welcomeBonusGiven, isTrue);
      expect(numericAndStrings.welcomeCoins, 100);
      expect(numericAndStrings.validityDays, 90);
      expect(numericAndStrings.coinsBalance, 150);
      expect(numericAndStrings.expiryDate, '2027-06-01 00:00:00');
      expect(numericAndStrings.daysLeft, 88);
      expect(numericAndStrings.coinsExpired, isFalse);
      expect(numericAndStrings.rawJson['led_id'], 612);

      final nullAndEmpty = VerifyOtpResponseModel.fromJson(const {
        'error': false,
        'error_msg': null,
        'led_id': '',
        'user_id': null,
        'email': null,
        'city': '',
        'location': null,
        'cat': null,
        'cat_name': '',
        'role': null,
        'cus_type': null,
        'cus_type_name': '',
        'f_token': '   ',
      });

      expect(nullAndEmpty.ledId, isNull);
      expect(nullAndEmpty.userId, isNull);
      expect(nullAndEmpty.email, '');
      expect(nullAndEmpty.city, '');
      expect(nullAndEmpty.location, '');
      expect(nullAndEmpty.cat, '');
      expect(nullAndEmpty.catName, '');
      expect(nullAndEmpty.role, '');
      expect(nullAndEmpty.cusType, '');
      expect(nullAndEmpty.cusTypeName, '');
      expect(nullAndEmpty.fToken, '');
    },
  );

  test(
    'CategoryListResponseModel and CategorySaveResponseModel parse Owner/Customer options, empty lists, numeric values, and cus_type fields safely',
    () {
      final listParsed = CategoryListResponseModel.fromJson(const {
        'error': false,
        'error_msg': ' Category list ',
        'data': [
          {'value': 1, 'name': ' Owner '},
          {'value': '2', 'name': ' Customer '},
          {'value': '', 'name': 'IgnoredEmptyValue'},
          {'value': null, 'name': null},
        ],
      });
      expect(listParsed.error, isFalse);
      expect(listParsed.errorMsg, 'Category list');
      expect(listParsed.data.length, 2);
      expect(listParsed.data[0].value, '1');
      expect(listParsed.data[0].name, 'Owner');
      expect(listParsed.data[1].value, '2');
      expect(listParsed.data[1].name, 'Customer');

      final emptyListParsed = CategoryListResponseModel.fromJson(const {
        'error': false,
        'error_msg': 'Category list',
        'data': <dynamic>[],
      });
      expect(emptyListParsed.error, isFalse);
      expect(emptyListParsed.data, isEmpty);

      final saveParsed = CategorySaveResponseModel.fromJson(const {
        'error': false,
        'error_msg': ' Category saved ',
        'cat': '2',
        'cat_name': ' Customer ',
        'cus_type': 2,
        'cus_type_name': ' Customer ',
      });
      expect(saveParsed.error, isFalse);
      expect(saveParsed.errorMsg, 'Category saved');
      expect(saveParsed.cat, '2');
      expect(saveParsed.catName, 'Customer');
      expect(saveParsed.cusType, '2');
      expect(saveParsed.cusTypeName, 'Customer');
      expect(saveParsed.rawJson['cus_type'], 2);

      final saveNullEmpty = CategorySaveResponseModel.fromJson(const {
        'error': true,
        'error_msg': null,
        'cat': null,
        'cat_name': '',
        'cus_type': null,
        'cus_type_name': null,
      });
      expect(saveNullEmpty.error, isTrue);
      expect(saveNullEmpty.errorMsg, '');
      expect(saveNullEmpty.cat, '');
      expect(saveNullEmpty.catName, '');
      expect(saveNullEmpty.cusType, '');
      expect(saveNullEmpty.cusTypeName, '');
    },
  );

  test(
    'PincodeLookupResponseModel and ProfileSaveResponseModel parse complete payloads, independent profile flags, image fields, and empty/null defaults safely',
    () {
      final pincodeModel = PincodeLookupResponseModel.fromJson(const {
        'error': false,
        'error_msg': 'Pincode found',
        'data': {
          'pincode': 641001,
          'city': 'Coimbatore',
          'district': 'Coimbatore',
          'state': 'Tamil Nadu',
          'city_raw': 'COIMBATORE',
          'state_raw': 'TAMIL NADU',
          'areas': [
            'Coimbatore Bazaar SO',
            'Coimbatore HO',
            'Coimbatore HO',
            '  ',
          ],
        },
      });
      expect(pincodeModel.error, isFalse);
      expect(pincodeModel.errorMsg, 'Pincode found');
      expect(pincodeModel.data, isNotNull);
      expect(pincodeModel.data!.pincode, '641001');
      expect(pincodeModel.data!.city, 'Coimbatore');
      expect(pincodeModel.data!.district, 'Coimbatore');
      expect(pincodeModel.data!.formattedDistrictCity, 'Coimbatore');
      expect(pincodeModel.data!.state, 'Tamil Nadu');
      expect(pincodeModel.data!.areas, [
        'Coimbatore Bazaar SO',
        'Coimbatore HO',
      ]);

      final profileModel = ProfileSaveResponseModel.fromJson(const {
        'error': false,
        'error_msg': 'Profile saved successfully',
        'data': {
          'led_id': 5,
          'user_id': 5,
          'cid': '77773333',
          'mobile': '8608205304',
          'name': 'Sri Raman',
          'email': 'example@gmail.com',
          'city': 'Coimbatore',
          'district': 'Coimbatore',
          'location': 'Coimbatore HO',
          'address': 'Test address',
          'state': 'Tamil Nadu',
          'pincode': '641001',
          'image': 'img.png',
          'profile_image': 'prof.png',
          'image_url': 'https://true-bus.in/uploads/prof.png',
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
      });
      expect(profileModel.error, isFalse);
      expect(profileModel.data, isNotNull);
      expect(profileModel.data!.ledId, 5);
      expect(profileModel.data!.userId, 5);
      expect(profileModel.data!.name, 'Sri Raman');
      expect(profileModel.data!.image, 'img.png');
      expect(profileModel.data!.profileImage, 'prof.png');
      expect(
        profileModel.data!.imageUrl,
        'https://true-bus.in/uploads/prof.png',
      );
      expect(
        profileModel.data!.resolvedImageUrl,
        'https://true-bus.in/uploads/prof.png',
      );
      expect(profileModel.data!.coinsBalance, 100);
      expect(profileModel.data!.expiryDate, '2027-03-28 10:00:11');
      expect(profileModel.data!.daysLeft, 90);
      expect(profileModel.data!.coinsExpired, isFalse);
      // Independent profile_percent (83) and profile_done (true) preserved as returned
      expect(profileModel.data!.profilePercent, 83);
      expect(profileModel.data!.profileDone, isTrue);

      final emptyProfile = ProfileSaveResponseModel.fromJson(const {
        'error': true,
        'error_msg': null,
        'data': null,
      });
      expect(emptyProfile.error, isTrue);
      expect(emptyProfile.errorMsg, '');
      expect(emptyProfile.data, isNull);
    },
  );

  test(
    'Profile View API (2511) validates tokens, deduplicates concurrent requests, hydrates ProfileProvider/AuthProvider/Storage, and preserves cached data on failure',
    () async {
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      final auth = AuthProvider();
      final profileProvider = ProfileProvider();
      addTearDown(() {
        auth.dispose();
        profileProvider.dispose();
        UserProfileService.reset();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        FlutterSecureStorage.setMockInitialValues({});
      });

      // 1. Missing or whitespace-only token throws UnauthorizedApiException with zero HTTP calls
      int httpCalls = 0;
      ApiWrapper.client = MockClient((_) async {
        httpCalls++;
        return http.Response(jsonEncode({'error': false}), 200);
      });

      await expectLater(
        () => AuthApiService.fetchProfile(cid: ApiConfig.cid, token: ''),
        throwsA(isA<UnauthorizedApiException>()),
      );
      await expectLater(
        () => AuthApiService.fetchProfile(cid: ApiConfig.cid, token: '   '),
        throwsA(isA<UnauthorizedApiException>()),
      );
      // Without authenticated session, ProfileProvider.fetchProfile skips safely with 0 HTTP calls
      expect(await profileProvider.fetchProfile(authProvider: auth), isFalse);
      expect(httpCalls, 0);

      // 2. Establish verified session via mocked 2500/2501 and test concurrent 2511 deduplication + full hydration
      final Completer<http.Response> viewCompleter = Completer<http.Response>();
      int viewCalls = 0;
      Map<String, String>? lastViewFields;
      String? lastViewContentType;

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        final type = fields['type'];
        if (type == '2500') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 5,
              'cid': ApiConfig.cid,
              'mobile': '8608205304',
              'f_token': 'verified_tok_2511',
              'is_new_user': false,
            }),
            200,
          );
        }
        if (type == '2501') {
          return http.Response(
            jsonEncode({
              'error': false,
              'user_id': 5,
              'cid': ApiConfig.cid,
              'mobile': '8608205304',
              'f_token': 'verified_tok_2511',
              'cus_type': '2',
              'cus_type_name': 'Customer',
            }),
            200,
          );
        }
        if (type == '2511') {
          viewCalls++;
          lastViewFields = fields;
          lastViewContentType =
              request.headers['content-type'] ??
              request.headers['Content-Type'];
          return viewCompleter.future;
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      expect(await auth.submitMobileNumber('8608205304'), 'otp');
      expect(await auth.verifyOtp('8608205304', otpOverride: '123456'), isTrue);

      final Future<bool> req1 = profileProvider.fetchProfile(
        authProvider: auth,
      );
      final Future<bool> req2 = profileProvider.fetchProfile(
        authProvider: auth,
      );

      viewCompleter.complete(
        http.Response(
          jsonEncode({
            'error': false,
            'error_msg': 'Profile fetched successfully',
            'data': {
              'led_id': 5,
              'user_id': 5,
              'cid': '77773333',
              'mobile': '8608205304',
              'name': 'Sri Raman',
              'email': 'sriramanselvi98@gmail.com',
              'city': 'Tenkasi',
              'district': 'Tenkasi',
              'location': 'Puliyangudi',
              'address': '',
              'state': 'Tamil Nadu',
              'pincode': '627855',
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
        ),
      );

      final results = await Future.wait([req1, req2]);
      expect(results, [true, true]);
      expect(viewCalls, 1);
      expect(lastViewContentType, startsWith('multipart/form-data; boundary='));
      expect(lastViewFields, {
        'cid': '77773333',
        'type': '2511',
        'token': 'verified_tok_2511',
        'device_id': '44',
        'lt': '11',
        'ln': '11',
      });

      expect(profileProvider.profile.name, 'Sri Raman');
      expect(profileProvider.profile.email, 'sriramanselvi98@gmail.com');
      expect(profileProvider.profile.pincode, '627855');
      expect(profileProvider.city, 'Tenkasi');
      expect(profileProvider.district, 'Tenkasi');
      expect(profileProvider.state, 'Tamil Nadu');
      expect(profileProvider.area, 'Puliyangudi');
      expect(profileProvider.availableAreas, ['Puliyangudi']);
      expect(profileProvider.profilePercent, 83);
      expect(profileProvider.profileDone, isTrue);

      final stored = await AuthStorageService.readVerifiedSession();
      expect(stored['name'], 'Sri Raman');
      expect(stored['email'], 'sriramanselvi98@gmail.com');
      expect(stored['location'], 'Puliyangudi');
      expect(stored['cus_type'], '2');

      // 3. Network failure (SocketException) preserves previously saved profile data
      ApiWrapper.client = MockClient(
        (_) async => throw const SocketException('No internet'),
      );
      expect(
        await profileProvider.fetchProfile(authProvider: auth, force: true),
        isFalse,
      );
      expect(
        profileProvider.profileErrorMessage,
        'No internet connection. Please check your network and try again.',
      );
      expect(profileProvider.profile.name, 'Sri Raman');
      expect(profileProvider.profile.pincode, '627855');

      // 4. API unauthorized failure clears auth session safely
      ApiWrapper.client = MockClient((_) async => http.Response('denied', 401));
      expect(
        await profileProvider.fetchProfile(authProvider: auth, force: true),
        isFalse,
      );
      expect(auth.isAuthenticated, isFalse);
      expect(await AuthStorageService.getToken(), isNull);
    },
  );

  group('Logout API (2502) & Protected Session Expiry', () {
    test(
      'AuthApiService.logout sends multipart type 2502 with active f_token and optional led_id, parses varying user_ids, and rejects missing tokens',
      () async {
        FlutterSecureStorage.setMockInitialValues({});
        DeviceInfoService.setTestDeviceId('logout_dev_99');
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        int httpCalls = 0;
        String? capturedContentType;
        Map<String, String> capturedFields = {};

        ApiWrapper.client = MockClient((request) async {
          httpCalls++;
          capturedContentType =
              request.headers['content-type'] ??
              request.headers['Content-Type'];
          final boundaryMatch = RegExp(
            r'boundary=([^;\s]+)',
          ).firstMatch(capturedContentType ?? '');
          capturedFields = {};
          if (boundaryMatch != null) {
            final boundary = '--${boundaryMatch.group(1)!}';
            final body = utf8.decode(request.bodyBytes, allowMalformed: true);
            for (final part in body.split(boundary)) {
              final headerEnd = part.indexOf('\r\n\r\n');
              if (headerEnd < 0) continue;
              final header = part.substring(0, headerEnd);
              var value = part.substring(headerEnd + 4);
              if (value.endsWith('\r\n')) {
                value = value.substring(0, value.length - 2);
              }
              final nameMatch = RegExp(r'name="([^"]+)"').firstMatch(header);
              if (nameMatch != null) {
                capturedFields[nameMatch.group(1)!] = value;
              }
            }
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Logged out successfully',
              'user_id': httpCalls == 1 ? '4' : 12,
              'cid': '77773333',
            }),
            200,
          );
        });

        // 1. Missing token -> rejects immediately with zero HTTP calls
        await expectLater(
          () => AuthApiService.logout(),
          throwsA(isA<UnauthorizedApiException>()),
        );
        expect(httpCalls, 0);

        // 2. Stored session WITH led_id -> sends led_id and active f_token
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'live_tok_alpha',
          'auth_led_id': '2005',
          'auth_user_id': '199',
        });
        final resWithLed = await AuthApiService.logout();
        expect(httpCalls, 1);
        expect(capturedContentType, startsWith('multipart/form-data;'));
        expect(capturedFields, {
          'cid': '77773333',
          'type': '2502',
          'token': 'live_tok_alpha',
          'led_id': '2005',
          'device_id': 'logout_dev_99',
          'lt': '11',
          'ln': '11',
        });
        expect(resWithLed, isA<LogoutResponseModel>());
        expect(resWithLed.error, isFalse);
        expect(resWithLed.userId, '4');

        // 3. Stored session WITHOUT led_id or user_id -> omits led_id cleanly
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'live_tok_beta',
        });
        final resWithoutLed = await AuthApiService.logout();
        expect(httpCalls, 2);
        expect(capturedFields.containsKey('led_id'), isFalse);
        expect(capturedFields['token'], 'live_tok_beta');
        expect(resWithoutLed.error, isFalse);
        expect(resWithoutLed.userId, '12');
      },
    );

    test(
      'AuthProvider.performLogout retains valid session on network/backend errors, clears session only on success or already-expired token, and matches Session logged out messages accurately',
      () async {
        DeviceInfoService.setTestDeviceId('logout_prov_dev');
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'active_session_tok',
          'auth_user_id': '45',
          'auth_led_id': '45',
          'auth_mobile': '9876543210',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
        });

        final auth = AuthProvider();
        addTearDown(auth.dispose);
        expect(await auth.restoreSession(), isTrue);
        expect(auth.fToken, 'active_session_tok');
        expect(auth.ledId, 45);

        // Unauthorized message discrimination: expiry vs ordinary errors
        expect(
          AuthSessionCoordinator.isUnauthorizedErrorMessage(
            'Session logged out. Please login again.',
          ),
          isTrue,
        );
        expect(
          AuthSessionCoordinator.isUnauthorizedErrorMessage(
            'Registration number already exists',
          ),
          isFalse,
        );
        expect(
          AuthSessionCoordinator.isUnauthorizedErrorMessage(
            'Unable to log out right now',
          ),
          isFalse,
        );

        // 1. Network exception -> retains local session
        ApiWrapper.client = MockClient(
          (_) async => throw const SocketException('Network down'),
        );
        final netOutcome = await auth.performLogout();
        expect(netOutcome.success, isFalse);
        expect(netOutcome.shouldNavigateToLogin, isFalse);
        expect(auth.isAuthenticated, isTrue);
        expect(auth.fToken, 'active_session_tok');
        expect(await AuthStorageService.getToken(), 'active_session_tok');

        // 2. Ordinary backend failure -> retains local session
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({'error': true, 'error_msg': 'Server busy try later'}),
            200,
          ),
        );
        final errOutcome = await auth.performLogout();
        expect(errOutcome.success, isFalse);
        expect(errOutcome.shouldNavigateToLogin, isFalse);
        expect(errOutcome.message, 'Server busy try later');
        expect(auth.isAuthenticated, isTrue);
        expect(await AuthStorageService.getToken(), 'active_session_tok');

        // 3. Success response -> clears token, led_id, user_id & session state
        ApiWrapper.client = MockClient(
          (_) async => http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Logged out successfully',
              'user_id': '45',
              'cid': '77773333',
            }),
            200,
          ),
        );
        final okOutcome = await auth.performLogout();
        expect(okOutcome.success, isTrue);
        expect(okOutcome.shouldNavigateToLogin, isTrue);
        expect(okOutcome.message, 'Logged out successfully');
        expect(auth.isAuthenticated, isFalse);
        expect(auth.fToken, isNull);
        expect(auth.userId, isNull);
        expect(auth.ledId, isNull);
        expect(await AuthStorageService.getToken(), isNull);
        expect(await AuthStorageService.getLedId(), isNull);
        expect(await AuthStorageService.hasValidSession(), isFalse);
      },
    );
  });
}
