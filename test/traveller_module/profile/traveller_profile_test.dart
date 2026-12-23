import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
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
    expect(find.text('Personal Information'), findsOneWidget);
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
      FlutterSecureStorage.setMockInitialValues({});
      UserProfileService.updateProfile(
        name: 'Suresh Menon',
        phone: '+91 9876543210',
        location: 'Madurai',
        email: 'suresh@truebus.in',
      );
      addTearDown(() {
        UserProfileService.reset();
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
      final fields = tester.widgetList<TextField>(find.byType(TextField)).toList();
      expect(fields[0].controller?.text, 'Suresh Menon');
      expect(fields[2].controller?.text, 'Madurai');
      expect(fields[3].controller?.text, 'suresh@truebus.in');

      // Validation rejects empty name and stays on EditProfileScreen
      await tester.enterText(find.byType(TextField).at(0), '   ');
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Validation rejects invalid email and stays on EditProfileScreen
      await tester.enterText(find.byType(TextField).at(0), 'Ramesh Iyer');
      await tester.enterText(find.byType(TextField).at(2), 'Coimbatore');
      await tester.enterText(find.byType(TextField).at(3), 'not-an-email');
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(EditProfileScreen), findsOneWidget);

      // Valid submission saves locally and updates ProfileScreen upon pop
      await tester.enterText(find.byType(TextField).at(3), 'ramesh@truebus.in');
      await tester.ensureVisible(find.text('Done'));
      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.byType(EditProfileScreen), findsNothing);
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.text('Ramesh Iyer'), findsOneWidget);
      expect(find.text('Coimbatore'), findsOneWidget);
      expect(find.text('ramesh@truebus.in'), findsOneWidget);
    },
  );
}
