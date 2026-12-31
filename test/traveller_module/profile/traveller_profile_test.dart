import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:true_travels/features/auth/models/category_list_response_model.dart';
import 'package:true_travels/features/auth/providers/auth_provider.dart';
import 'package:true_travels/features/auth/services/auth_api_service.dart';
import 'package:true_travels/features/auth/services/auth_storage_service.dart';
import 'package:true_travels/features/common/api/api_config.dart';
import 'package:true_travels/features/common/api/api_wrapper.dart';
import 'package:true_travels/features/common/providers/profile_provider.dart';
import 'package:true_travels/features/common/providers/theme_provider.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/main.dart';
import 'package:true_travels/owner_module/listing/presentation/listing_workspace_screen.dart';
import 'package:true_travels/owner_module/listing/providers/owner_vehicle_listing_provider.dart';
import 'package:true_travels/owner_module/profile/presentation/owner_profile_screen.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/profile_screen.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/traveller_module/features/profile/domain/user_profile_service.dart';
import 'package:true_travels/traveller_module/features/profile/presentation/edit_profile_screen.dart';
import 'package:true_travels/utils/screen_util.dart';
import '../../helpers/test_helpers.dart';

void main() {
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
        wrapWithProviders(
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
      wrapWithProviders(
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
    expect(find.text('Personal Details'), findsOneWidget);
    expect(find.text('Location Details'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Maybe Later'), findsOneWidget);

    // Verify when opened from Profile Screen (isInitialSetup: false), Maybe Later is NOT shown
    await tester.pumpWidget(
      wrapWithProviders(
        const MaterialApp(home: EditProfileScreen(isInitialSetup: false)),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Maybe Later'), findsNothing);
  });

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
        wrapWithProviders(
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

      final textFields =
          tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(textFields, hasLength(8));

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

      // Verify outer rounded Container border remains intact for all 8 TextFields + Area dropdown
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
      expect(outerContainers, hasLength(9));

      // Verify unfocused InputDecorator inherits no enabled/focused border
      for (int i = 0; i < 8; i++) {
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

      // Focus and enter text in Full Name, Email, and Full Address
      final nameFinder = find.byKey(const ValueKey('profile_full_name_field'));
      await tester.tap(nameFinder);
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: nameFinder,
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(nameFinder, 'Karthik Raja');
      expect(find.text('Karthik Raja'), findsOneWidget);

      final emailFinder = find.byKey(const ValueKey('profile_email_field'));
      await tester.ensureVisible(emailFinder);
      await tester.tap(emailFinder);
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: emailFinder,
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(emailFinder, 'karthik@example.com');
      expect(find.text('karthik@example.com'), findsOneWidget);

      final addressFinder = find.byKey(const ValueKey('profile_address_field'));
      await tester.ensureVisible(addressFinder);
      await tester.tap(addressFinder);
      await tester.pump();
      expect(
        tester
            .widget<InputDecorator>(
              find.descendant(
                of: addressFinder,
                matching: find.byType(InputDecorator),
              ),
            )
            .isFocused,
        isTrue,
      );
      await tester.enterText(addressFinder, '12 Race Course Road');
      expect(find.text('12 Race Course Road'), findsOneWidget);

      // Mobile Number, Account Category, District/City, and State remain readOnly
      final mobileField = tester.widget<TextField>(
        find.byKey(const ValueKey('profile_mobile_field')),
      );
      expect(mobileField.readOnly, isTrue);
      expect(mobileField.controller?.text, '9876500090');
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_category_field')),
            )
            .readOnly,
        isTrue,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_district_city_field')),
            )
            .readOnly,
        isTrue,
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_state_field')),
            )
            .readOnly,
        isTrue,
      );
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
        wrapWithProviders(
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
        wrapWithProviders(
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
    'Phase 4 Journey 5: Customer Profile -> Edit Profile validates invalid inputs, saves updates to ProfileProvider, and displays updated profile details',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');
      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2507') {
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
                'areas': ['Coimbatore Bazaar SO', 'Coimbatore HO'],
              },
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });
      UserProfileService.updateProfile(
        name: 'Suresh Menon',
        phone: '+91 9876543210',
        location: 'Madurai',
        email: 'suresh@truebus.in',
        pincode: '625001',
        city: 'Madurai',
        district: 'Madurai',
        state: 'Tamil Nadu',
      );
      addTearDown(() {
        UserProfileService.reset();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            theme: AppTheme.lightTheme,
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

      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Prefilled initial values
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_full_name_field')),
            )
            .controller
            ?.text,
        'Suresh Menon',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_email_field')),
            )
            .controller
            ?.text,
        'suresh@truebus.in',
      );

      // Validation rejects empty name and stays on EditProfileScreen
      await tester.enterText(
        find.byKey(const ValueKey('profile_full_name_field')),
        '   ',
      );
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(EditProfileScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Validation rejects invalid email and stays on EditProfileScreen
      await tester.enterText(
        find.byKey(const ValueKey('profile_full_name_field')),
        'Ramesh Iyer',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '641001',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('profile_email_field')),
        'not-an-email',
      );
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(EditProfileScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();

      // Select returned area and fix email -> saves locally and updates ProfileScreen upon pop
      final areaDropdownFinder = find.byKey(
        const ValueKey('profile_area_dropdown'),
      );
      await tester.ensureVisible(areaDropdownFinder);
      await tester.tap(areaDropdownFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coimbatore HO').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('profile_email_field')),
        'ramesh@truebus.in',
      );
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Ramesh Iyer'), findsOneWidget);
      expect(find.text('Coimbatore HO'), findsOneWidget);
      expect(find.text('ramesh@truebus.in'), findsOneWidget);
    },
  );

  testWidgets(
    'Profile Details Pincode Lookup (2507) loads readable District/City, State, dynamic areas, clears stale values on change/failure, and deduplicates requests',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      final List<Map<String, String>> pincodeRequests = [];
      final List<String?> pincodeContentTypes = [];
      Completer<http.Response>? firstLookupCompleter;
      int lookupCall = 0;

      ApiWrapper.client = MockClient((request) async {
        final fields = parseRequestFields(request);
        if (fields['type'] == '2507') {
          lookupCall++;
          pincodeRequests.add(fields);
          pincodeContentTypes.add(
            request.headers['content-type'] ?? request.headers['Content-Type'],
          );
          if (lookupCall == 1) {
            return firstLookupCompleter!.future;
          }
          if (fields['pincode'] == '641002') {
            return http.Response(
              jsonEncode({'error': true, 'error_msg': 'Pincode not found'}),
              200,
            );
          }
          if (fields['pincode'] == '600001') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Pincode found',
                'data': {
                  'pincode': '600001',
                  'city': 'Chennai',
                  'district': 'Chennai District',
                  'state': 'Tamil Nadu',
                  'city_raw': 'CHENNAI',
                  'state_raw': 'TAMIL NADU',
                  'areas': <dynamic>[],
                },
              }),
              200,
            );
          }
        }
        return http.Response(jsonEncode({'error': true}), 200);
      });

      final authProvider = AuthProvider();
      authProvider.setMobileNumber('9876543210');
      authProvider.selectCategory(const CategoryItem(value: '1', name: 'Owner'));
      final profileProvider = ProfileProvider();

      addTearDown(() {
        authProvider.dispose();
        profileProvider.dispose();
        UserProfileService.reset();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      firstLookupCompleter = Completer<http.Response>();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: const MaterialApp(
            home: EditProfileScreen(isInitialSetup: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Mobile Number & Account Category auto-populated as read-only
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_mobile_field')),
            )
            .controller
            ?.text,
        '9876543210',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_category_field')),
            )
            .controller
            ?.text,
        'Owner',
      );

      // Invalid pincode (< 6 digits) does not call API
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '6410',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(lookupCall, 0);

      // Valid 6-digit pincode triggers debounced 2507 lookup & shows loading indicator
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '641001',
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(lookupCall, 1);
      expect(profileProvider.isPincodeLoading, isTrue);

      firstLookupCompleter.complete(
        http.Response(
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
              'areas': ['Coimbatore Bazaar SO', 'Coimbatore HO'],
            },
          }),
          200,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        pincodeContentTypes.single,
        startsWith('multipart/form-data; boundary='),
      );
      expect(pincodeRequests.single, {
        'cid': ApiConfig.cid,
        'type': '2507',
        'pincode': '641001',
        'device_id': '44',
        'lt': '11',
        'ln': '11',
      });
      // Human-readable values shown (not uppercase city_raw/state_raw)
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_district_city_field')),
            )
            .controller
            ?.text,
        'Coimbatore',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_state_field')),
            )
            .controller
            ?.text,
        'Tamil Nadu',
      );
      expect(find.text('COIMBATORE'), findsNothing);
      expect(find.text('TAMIL NADU'), findsNothing);

      // Duplicate lookup for unchanged pincode 641001 is prevented
      expect(await profileProvider.lookupPincode('641001'), isTrue);
      expect(lookupCall, 1);

      // Select an area, then change pincode to failing pincode -> stale values cleared immediately
      final areaFinder = find.byKey(const ValueKey('profile_area_dropdown'));
      await tester.ensureVisible(areaFinder);
      await tester.tap(areaFinder);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coimbatore HO').last);
      await tester.pumpAndSettle();
      expect(profileProvider.area, 'Coimbatore HO');

      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '641002',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(lookupCall, 2);
      expect(find.text('Pincode not found'), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_district_city_field')),
            )
            .controller
            ?.text,
        '',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_state_field')),
            )
            .controller
            ?.text,
        '',
      );
      expect(profileProvider.area, '');
      expect(profileProvider.availableAreas, isEmpty);

      // Lookup with distinct district + city and empty areas array works safely
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '600001',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(lookupCall, 3);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_district_city_field')),
            )
            .controller
            ?.text,
        'Chennai District / Chennai',
      );
      expect(profileProvider.city, 'Chennai');
      expect(profileProvider.district, 'Chennai District');
      expect(profileProvider.availableAreas, isEmpty);
    },
  );

  testWidgets(
    'Profile Insert API (2510) sends multipart fields, supports optional image upload, guards duplicates, preserves form on failure, and stores independent profile_percent & profile_done on success',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      // Create temporary valid PNG and invalid >2MB / unsupported files using real IO
      late final Directory tempDir;
      late final File validPng;
      await tester.runAsync(() async {
        tempDir = await Directory.systemTemp.createTemp('truebus_prof_test');
        validPng = File('${tempDir.path}/avatar.png')
          ..writeAsBytesSync(const [137, 80, 78, 71, 13, 10, 26, 10]);
        final invalidExt = File('${tempDir.path}/doc.pdf')
          ..writeAsBytesSync(const [1, 2, 3, 4]);
        final oversizedPng = File('${tempDir.path}/big.png')
          ..writeAsBytesSync(List<int>.filled(2 * 1024 * 1024 + 5, 1));

        expect(
          await AuthApiService.validateProfileImageFile(validPng.path),
          isNull,
        );
        expect(
          await AuthApiService.validateProfileImageFile(invalidExt.path),
          contains('JPG, PNG, or WEBP'),
        );
        expect(
          await AuthApiService.validateProfileImageFile(oversizedPng.path),
          contains('2 MB'),
        );
      });

      final List<Map<String, String>> saveRequests = [];
      final List<String> saveContentTypes = [];
      final List<String> saveRawBodies = [];
      Completer<http.Response>? saveCompleter;
      bool failSave = true;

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
              'f_token': 'verified_prof_tok_5',
              'is_new_user': false,
              'cat': '2',
              'cat_name': 'Customer',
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
              'f_token': 'verified_prof_tok_5',
              'cus_type': '2',
              'cus_type_name': 'Customer',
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
                'areas': ['Coimbatore HO', 'Sukrawarpettai SO'],
              },
            }),
            200,
          );
        }
        if (type == '2510') {
          saveRequests.add(fields);
          saveContentTypes.add(
            request.headers['content-type'] ??
                request.headers['Content-Type'] ??
                '',
          );
          saveRawBodies.add(latin1.decode(request.bodyBytes));
          final activeCompleter = saveCompleter;
          if (activeCompleter != null && !activeCompleter.isCompleted) {
            return activeCompleter.future;
          }
          if (failSave) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Server failed to save profile',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile saved successfully',
              'data': {
                'led_id': 5,
                'user_id': 5,
                'cid': ApiConfig.cid,
                'mobile': '8608205304',
                'name': fields['name'],
                'email': fields['email'] ?? '',
                'city': 'Coimbatore',
                'district': 'Coimbatore',
                'location': fields['location'] ?? '',
                'address': fields['address'] ?? '',
                'state': 'Tamil Nadu',
                'pincode': '641001',
                'image': 'avatar.png',
                'profile_image': '',
                'image_url': 'https://true-bus.in/uploads/avatar.png',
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

      final authProvider = AuthProvider();
      final profileProvider = ProfileProvider();
      addTearDown(() {
        authProvider.dispose();
        profileProvider.dispose();
        UserProfileService.reset();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      expect(await authProvider.submitMobileNumber('8608205304'), 'otp');
      expect(
        await authProvider.verifyOtp('8608205304', otpOverride: '123456'),
        isTrue,
      );

      // 1. Concurrent submitProfileDetails calls only emit one 2510 request; failed save preserves local state
      saveCompleter = Completer<http.Response>();
      await tester.runAsync(() async {
        final Future<bool> firstAttempt = profileProvider.submitProfileDetails(
          authProvider: authProvider,
          name: 'Sri Raman',
          pincode: '641001',
          city: 'Coimbatore',
          state: 'Tamil Nadu',
          location: 'Coimbatore HO',
          imagePath: validPng.path,
        );
        final Future<bool> duplicateAttempt =
            profileProvider.submitProfileDetails(
          authProvider: authProvider,
          name: 'Sri Raman',
          pincode: '641001',
        );
        expect(await duplicateAttempt, isFalse);

        saveCompleter!.complete(
          http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Server failed to save profile',
            }),
            200,
          ),
        );
        expect(await firstAttempt, isFalse);
      });
      expect(saveRequests.length, 1);
      expect(
        saveContentTypes.single,
        startsWith('multipart/form-data; boundary='),
      );
      expect(saveRequests.single['type'], '2510');
      expect(saveRequests.single['token'], 'verified_prof_tok_5');
      expect(saveRequests.single.containsKey('email'), isFalse);
      expect(saveRequests.single.containsKey('address'), isFalse);
      expect(saveRawBodies.single, contains('name="image"; filename="avatar.png"'));
      expect(profileProvider.profile.name, '');

      // 2. UI flow: fail preserves entered form values, retry succeeds and updates state cleanly
      saveCompleter = null;
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
          ],
          child: const MaterialApp(
            home: EditProfileScreen(isInitialSetup: false),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('profile_full_name_field')),
        'Sri Raman',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile_email_field')),
        'example@gmail.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile_pincode_field')),
        '641001',
      );
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('profile_area_dropdown')),
      );
      await tester.tap(find.byKey(const ValueKey('profile_area_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Coimbatore HO').last);
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('profile_address_field')),
      );
      await tester.enterText(
        find.byKey(const ValueKey('profile_address_field')),
        'Test address',
      );

      // Failed save preserves entered form inputs
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.text('Server failed to save profile'), findsOneWidget);
      expect(find.byType(EditProfileScreen), findsOneWidget);
      ScaffoldMessenger.of(
        tester.element(find.byType(EditProfileScreen)),
      ).clearSnackBars();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_full_name_field')),
            )
            .controller
            ?.text,
        'Sri Raman',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_address_field')),
            )
            .controller
            ?.text,
        'Test address',
      );

      // Retry succeeds and stores independent profile_percent (83) & profile_done (true)
      failSave = false;
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(saveRequests.last['email'], 'example@gmail.com');
      expect(saveRequests.last['city'], 'Coimbatore');
      expect(saveRequests.last['state'], 'Tamil Nadu');
      expect(saveRequests.last['location'], 'Coimbatore HO');
      expect(saveRequests.last['address'], 'Test address');
      expect(profileProvider.profile.name, 'Sri Raman');
      expect(profileProvider.profile.email, 'example@gmail.com');
      expect(profileProvider.profile.pincode, '641001');
      expect(profileProvider.profile.area, 'Coimbatore HO');
      expect(profileProvider.profile.address, 'Test address');
      expect(
        profileProvider.imageUrl,
        'https://true-bus.in/uploads/avatar.png',
      );
      expect(profileProvider.profilePercent, 83);
      expect(profileProvider.profileDone, isTrue);
    },
  );

  testWidgets(
    'Profile View API (2511) hydrates Customer ProfileScreen, OwnerProfileScreen, and EditProfileScreen, prevents duplicate calls on rebuild, and handles errors safely',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('44');

      int profileViewCalls = 0;
      final List<Map<String, String>> profileViewRequests = [];
      final List<String?> profileViewContentTypes = [];
      bool failProfileView = false;
      String returnedImageUrl = 'https://true-bus.in/uploads/sri.png';
      String returnedCategoryId = '2';
      String returnedCategoryName = 'Customer';
      String returnedRole = 'customer';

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
              'f_token': 'verified_view_tok_5',
              'is_new_user': false,
              'cat': returnedCategoryId,
              'cat_name': returnedCategoryName,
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
              'f_token': 'verified_view_tok_5',
              'cus_type': returnedCategoryId,
              'cus_type_name': returnedCategoryName,
            }),
            200,
          );
        }
        if (type == '2511') {
          profileViewCalls++;
          profileViewRequests.add(fields);
          profileViewContentTypes.add(
            request.headers['content-type'] ?? request.headers['Content-Type'],
          );
          if (failProfileView) {
            return http.Response(
              jsonEncode({
                'error': true,
                'error_msg': 'Unable to fetch profile from server',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Profile fetched successfully',
              'data': {
                'led_id': 5,
                'user_id': 5,
                'cid': ApiConfig.cid,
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
                'image_url': returnedImageUrl,
                'cat': returnedCategoryId,
                'cat_name': returnedCategoryName,
                'cus_type': returnedCategoryId,
                'cus_type_name': returnedCategoryName,
                'role': returnedRole,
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

      final authProvider = AuthProvider();
      final profileProvider = ProfileProvider();
      final themeProvider = ThemeProvider();

      addTearDown(() {
        authProvider.dispose();
        profileProvider.dispose();
        themeProvider.dispose();
        UserProfileService.reset();
        ApiWrapper.resetClient();
        DeviceInfoService.setTestDeviceId(null);
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        FlutterSecureStorage.setMockInitialValues({});
      });

      expect(await authProvider.submitMobileNumber('8608205304'), 'otp');
      expect(
        await authProvider.verifyOtp('8608205304', otpOverride: '123456'),
        isTrue,
      );

      // 1. Customer ProfileScreen opens -> triggers 2511 once, displays server data & image_url
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
          ],
          child: MaterialApp(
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

      // Rebuild does not emit duplicate 2511 calls
      await themeProvider.setThemeMode(ThemeMode.dark);
      await tester.pumpAndSettle();
      await themeProvider.setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      expect(profileViewCalls, 1);
      final storedAfterView = await AuthStorageService.readVerifiedSession();
      expect(storedAfterView['name'], 'Sri Raman');
      expect(storedAfterView['location'], 'Puliyangudi');
      expect(
        profileViewContentTypes.single,
        startsWith('multipart/form-data; boundary='),
      );
      expect(profileViewRequests.single, {
        'cid': ApiConfig.cid,
        'type': '2511',
        'token': 'verified_view_tok_5',
        'device_id': '44',
        'lt': '11',
        'ln': '11',
      });
      expect(find.text('Welcome, Sri !'), findsOneWidget);
      expect(find.text('Sri Raman'), findsOneWidget);
      expect(find.text('sriramanselvi98@gmail.com'), findsOneWidget);
      expect(find.text('Puliyangudi'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is NetworkImage &&
              (w.image as NetworkImage).url ==
                  'https://true-bus.in/uploads/sri.png',
        ),
        findsOneWidget,
      );

      // 2. EditProfileScreen opens -> fetches 2511 & populates all saved fields cleanly (including Pincode/City/State/Area dropdown)
      returnedImageUrl = '';
      await tester.tap(find.text('Edit Profile'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsOneWidget);
      expect(profileViewCalls, 2);

      // Rebuild EditProfileScreen does not fire duplicate 2511 calls
      profileProvider.selectArea('Puliyangudi');
      await tester.pumpAndSettle();
      expect(profileViewCalls, 2);

      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_full_name_field')),
            )
            .controller
            ?.text,
        'Sri Raman',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_email_field')),
            )
            .controller
            ?.text,
        'sriramanselvi98@gmail.com',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_mobile_field')),
            )
            .controller
            ?.text,
        '8608205304',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_category_field')),
            )
            .controller
            ?.text,
        'Customer',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_pincode_field')),
            )
            .controller
            ?.text,
        '627855',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_district_city_field')),
            )
            .controller
            ?.text,
        'Tenkasi',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_state_field')),
            )
            .controller
            ?.text,
        'Tamil Nadu',
      );
      expect(
        tester
            .widget<DropdownButton<String>>(
              find.byKey(const ValueKey('profile_area_dropdown')),
            )
            .value,
        'Puliyangudi',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey('profile_address_field')),
            )
            .controller
            ?.text,
        '',
      );
      // Empty server image_url does NOT erase existing local imageUrl
      expect(profileProvider.imageUrl, 'https://true-bus.in/uploads/sri.png');

      // 3. OwnerProfileScreen opens -> fetches 2511 and handles API failure without erasing cached profile
      returnedCategoryId = '1';
      returnedCategoryName = 'Owner';
      returnedRole = 'owner';
      failProfileView = true;

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
            ChangeNotifierProvider<ProfileProvider>.value(
              value: profileProvider,
            ),
            ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
          ],
          child: MaterialApp(
            key: UniqueKey(),
            home: Builder(
              builder: (context) {
                ScreenUtil.init(context);
                return const Scaffold(body: OwnerProfileScreen());
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(profileViewCalls, 3);
      expect(
        find.text('Unable to fetch profile from server'),
        findsOneWidget,
      );
      expect(find.text('Retry'), findsOneWidget);
      // Previously cached data stays visible when 2511 fails
      expect(find.text('Sri Raman'), findsOneWidget);
      expect(find.text('Puliyangudi'), findsOneWidget);

      // Tap Retry -> succeeds and clears error banner
      failProfileView = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(profileViewCalls, 4);
      expect(find.text('Unable to fetch profile from server'), findsNothing);
      expect(find.text('Welcome, Sri !'), findsOneWidget);
      expect(authProvider.selectedRole, UserRole.owner);
    },
  );

  group('Logout API 2502 UI Integration & Session Expiry Navigation', () {
    Map<String, String> parseFormFields(http.Request request) {
      final ct = request.headers['content-type'] ??
          request.headers['Content-Type'] ??
          '';
      final match = RegExp(r'boundary=([^;\s]+)').firstMatch(ct);
      if (match == null) return {};
      final boundary = '--${match.group(1)!}';
      final body = utf8.decode(request.bodyBytes, allowMalformed: true);
      final map = <String, String>{};
      for (final part in body.split(boundary)) {
        final idx = part.indexOf('\r\n\r\n');
        if (idx < 0) continue;
        final header = part.substring(0, idx);
        var val = part.substring(idx + 4);
        if (val.endsWith('\r\n')) val = val.substring(0, val.length - 2);
        final m = RegExp(r'name="([^"]+)"').firstMatch(header);
        if (m != null) map[m.group(1)!] = val;
      }
      return map;
    }

    testWidgets(
      'OwnerProfileScreen shows loading, prevents repeated logout taps, calls API 2502, clears session & Owner cache, preserves ThemeMode, and resets nav stack to LoginScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'owner_live_tok_2502',
          'auth_user_id': '310',
          'auth_led_id': '310',
          'auth_mobile': '9876543210',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        DeviceInfoService.setTestDeviceId('owner_logout_dev');

        int logoutCalls = 0;
        Map<String, String> lastLogoutFields = {};
        final completer = Completer<http.Response>();

        ApiWrapper.client = MockClient((request) async {
          final fields = parseFormFields(request);
          final type = fields['type'];
          if (type == '2511') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Profile fetched',
                'data': {
                  'led_id': 310,
                  'user_id': 310,
                  'cid': '77773333',
                  'mobile': '9876543210',
                  'name': 'Owner Mani',
                  'cat': '1',
                  'cat_name': 'Owner',
                },
              }),
              200,
            );
          }
          if (type == '2516') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'My buses',
                'count': 1,
                'data': [
                  {
                    'id': 88,
                    'bus_name': 'Owner Cached Coach',
                    'bus_number': 'TN 38 OC 0088',
                    'status': '1',
                    'status_name': 'Active',
                  },
                ],
              }),
              200,
            );
          }
          if (type == '2502') {
            logoutCalls++;
            lastLogoutFields = fields;
            return completer.future;
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
          SharedPreferences.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const TrueBusApp(
            initialThemeMode: ThemeMode.dark,
            home: Scaffold(body: OwnerProfileScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(OwnerProfileScreen));
        final authProv = Provider.of<AuthProvider>(ctx, listen: false);
        final ownerProv = Provider.of<OwnerVehicleListingProvider>(
          ctx,
          listen: false,
        );
        final themeProv = Provider.of<ThemeProvider>(ctx, listen: false);

        expect(await authProv.restoreSession(), isTrue);
        expect(await ownerProv.fetchMyBuses(), isTrue);
        expect(ownerProv.myBuses.length, 1);

        // Open logout dialog and tap confirm twice rapidly while in-flight
        await tester.scrollUntilVisible(find.text('Logout'), 250);
        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
        await tester.pump();
        expect(
          find.byKey(const ValueKey('logout_loading_indicator')),
          findsOneWidget,
        );
        expect(find.text('Logging out...'), findsOneWidget);

        // Second tap during loading must be ignored
        await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
        await tester.pump();
        expect(logoutCalls, 1);
        expect(lastLogoutFields['token'], 'owner_live_tok_2502');
        expect(lastLogoutFields['led_id'], '310');
        expect(lastLogoutFields['type'], '2502');

        // Complete backend 2502 response -> session cleared, nav reset to Login, theme preserved
        completer.complete(
          http.Response(
            jsonEncode({
              'error': false,
              'error_msg': 'Logged out successfully',
              'user_id': '1',
              'cid': '77773333',
            }),
            200,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
        expect(Navigator.of(tester.element(find.byType(LoginScreen))).canPop(), isFalse);
        expect(find.text('Logged out successfully'), findsOneWidget);
        expect(authProv.isAuthenticated, isFalse);
        expect(await AuthStorageService.getToken(), isNull);
        expect(ownerProv.myBuses, isEmpty);
        expect(themeProv.themeMode, ThemeMode.dark);
      },
    );

    testWidgets(
      'Customer ProfileScreen retains session and displays error on API 2502 failure, then logs out on retry',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'cust_live_tok_2502',
          'auth_user_id': '55',
          'auth_mobile': '9876500001',
          'auth_cus_type': '2',
          'auth_cus_type_name': 'Customer',
        });
        DeviceInfoService.setTestDeviceId('cust_logout_dev');

        int logoutCalls = 0;
        bool failLogout = true;

        ApiWrapper.client = MockClient((request) async {
          final fields = parseFormFields(request);
          final type = fields['type'];
          if (type == '2511') {
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Profile fetched',
                'data': {
                  'user_id': 55,
                  'cid': '77773333',
                  'mobile': '9876500001',
                  'name': 'Customer Priya',
                  'cat': '2',
                  'cat_name': 'Customer',
                },
              }),
              200,
            );
          }
          if (type == '2502') {
            logoutCalls++;
            if (failLogout) {
              throw const SocketException('Offline');
            }
            return http.Response(
              jsonEncode({
                'error': false,
                'error_msg': 'Logged out successfully',
                'user_id': '55',
                'cid': '77773333',
              }),
              200,
            );
          }
          return http.Response('{}', 200);
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const TrueBusApp(
            home: Scaffold(body: ProfileScreen()),
          ),
        );
        await tester.pumpAndSettle();

        final ctx = tester.element(find.byType(ProfileScreen));
        final authProv = Provider.of<AuthProvider>(ctx, listen: false);
        expect(await authProv.restoreSession(), isTrue);

        // Open logout dialog and tap Logout while offline
        await tester.scrollUntilVisible(find.text('Logout'), 250);
        await tester.tap(find.text('Logout'));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
        await tester.pumpAndSettle();

        expect(logoutCalls, 1);
        expect(find.byType(LoginScreen), findsNothing);
        expect(find.byKey(const ValueKey('logout_error_message')), findsOneWidget);
        expect(authProv.isAuthenticated, isTrue);
        expect(await AuthStorageService.getToken(), 'cust_live_tok_2502');

        // Retry after connectivity returns -> succeeds and clears stack to LoginScreen
        failLogout = false;
        await tester.tap(find.byKey(const ValueKey('confirm_logout_button')));
        await tester.pumpAndSettle();

        expect(logoutCalls, 2);
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(Navigator.of(tester.element(find.byType(LoginScreen))).canPop(), isFalse);
        expect(authProv.isAuthenticated, isFalse);
        expect(await AuthStorageService.getToken(), isNull);
      },
    );

    testWidgets(
      'Protected API returning "Session logged out. Please login again." clears session once, blocks subsequent token calls, and redirects to LoginScreen',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        FlutterSecureStorage.setMockInitialValues({
          'auth_cid': '77773333',
          'auth_f_token': 'logged_out_tok_123',
          'auth_user_id': '89',
          'auth_cus_type': '1',
          'auth_cus_type_name': 'Owner',
        });
        DeviceInfoService.setTestDeviceId('expiry_redirect_dev');

        int httpCalls = 0;
        ApiWrapper.client = MockClient((request) async {
          httpCalls++;
          return http.Response(
            jsonEncode({
              'error': true,
              'error_msg': 'Session logged out. Please login again.',
            }),
            200,
          );
        });

        addTearDown(() {
          ApiWrapper.resetClient();
          DeviceInfoService.setTestDeviceId(null);
          FlutterSecureStorage.setMockInitialValues({});
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          const TrueBusApp(home: ListingWorkspaceScreen()),
        );
        await tester.pumpAndSettle();

        // ListingWorkspaceScreen init called 2516 which returned "Session logged out. Please login again."
        expect(httpCalls, greaterThanOrEqualTo(1));
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.text('Session logged out. Please login again.'), findsOneWidget);
        expect(await AuthStorageService.getToken(), isNull);

        // Subsequent protected API call must be blocked locally without HTTP calls
        final callsAfterRedirect = httpCalls;
        await expectLater(
          () => AuthApiService.fetchProfile(),
          throwsA(isA<UnauthorizedApiException>()),
        );
        expect(httpCalls, callsAfterRedirect);
      },
    );
  });
}
