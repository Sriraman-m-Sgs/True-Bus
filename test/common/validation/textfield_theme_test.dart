import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/features/common/services/device_info_service.dart';
import 'package:true_travels/utils/app_theme.dart';
import 'package:true_travels/traveller_module/features/booking/presentation/booking_screen.dart';
import 'package:true_travels/login_screen/login_screen.dart';
import 'package:true_travels/traveller_module/home_screen/home_screen.dart';
import '../../helpers/test_helpers.dart';

void main() {
  testWidgets(
    'App-wide container-wrapped TextFields (LoginScreen, HomeScreen, BookingScreen) have no inner borders when focused or unfocused while preserving standalone themed borders',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      FlutterSecureStorage.setMockInitialValues({});
      DeviceInfoService.setTestDeviceId('textfield_theme_dev');
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
        DeviceInfoService.setTestDeviceId(null);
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
        wrapWithProviders(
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
        wrapWithProviders(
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

      // 3. BookingScreen: Pickup, Destination, Passengers, Approximate Distance (km), Requirements
      await tester.pumpWidget(
        wrapWithProviders(
          MaterialApp(
            key: UniqueKey(),
            theme: AppTheme.lightTheme,
            home: const BookingScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final bookingFields = find.byType(TextField);
      expect(bookingFields, findsNWidgets(5));
      for (int i = 0; i < 5; i++) {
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
}
