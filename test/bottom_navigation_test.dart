import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:true_travels/traveller_module/home_screen/widgets/curved_bottom_navigation_bar.dart';

void main() {
  testWidgets('CurvedBottomNavigationBar all 4 navigation states test',
      (WidgetTester tester) async {
    int selectedIndex = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: const SizedBox(),
          bottomNavigationBar: StatefulBuilder(
            builder: (context, setState) {
              return CurvedBottomNavigationBar(
                currentIndex: selectedIndex,
                onTap: (index) {
                  setState(() => selectedIndex = index);
                },
                tabs: const [
                  CurvedBottomNavTab(
                    label: 'Home',
                    inactiveIconAsset: 'Assets/traveller_module/home_assets/main_home_icon.png',
                    activeIconAsset: 'Assets/traveller_module/home_assets/dark_home_icon.png',
                  ),
                  CurvedBottomNavTab(
                    label: 'My Booking',
                    inactiveIconAsset: 'Assets/traveller_module/home_assets/main_calender_icon.png',
                    activeIconAsset: 'Assets/traveller_module/home_assets/dark_calender_icon.png',
                  ),
                  CurvedBottomNavTab(
                    label: 'Vehicle',
                    inactiveIconAsset: 'Assets/traveller_module/home_assets/main_van_icon.png',
                    activeIconAsset: 'Assets/traveller_module/home_assets/dark_van_icon.png',
                  ),
                  CurvedBottomNavTab(
                    label: 'Profile',
                    inactiveIconAsset: 'Assets/traveller_module/home_assets/main_profile_icon.png',
                    activeIconAsset: 'Assets/traveller_module/home_assets/dark_profile_icon.png',
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // 1. STATE 0: Home selected
    expect(selectedIndex, 0);
    // Find all Image.asset widgets
    expect(find.byType(CurvedBottomNavigationBar), findsOneWidget);

    // 2. STATE 1: My Booking selected
    await tester.tap(find.byKey(const ValueKey('nav_tab_1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selectedIndex, 1);

    // 3. STATE 2: Vehicle selected
    await tester.tap(find.byKey(const ValueKey('nav_tab_2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selectedIndex, 2);

    // 4. STATE 3: Profile selected
    await tester.tap(find.byKey(const ValueKey('nav_tab_3')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selectedIndex, 3);

    // Back to Home
    await tester.tap(find.byKey(const ValueKey('nav_tab_0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(selectedIndex, 0);
  });
}

