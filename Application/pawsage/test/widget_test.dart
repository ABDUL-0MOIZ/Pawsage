import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pawsage/core/widgets/app_shell.dart';

void main() {
  testWidgets('Dashboard navigation and center button work',
          (WidgetTester tester) async {
        bool centerPressed = false;

        await tester.pumpWidget(
          MaterialApp(
            home: AppShell(
              tabs: const [
                Text('Home Screen'),
                Text('Pets Screen'),
                Text('Vets Screen'),
                Text('Profile Screen'),
              ],
              items: const [
                ShellNavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home,
                  label: 'Home',
                ),
                ShellNavItem(
                  icon: Icons.pets_outlined,
                  activeIcon: Icons.pets,
                  label: 'My Pets',
                ),
                ShellNavItem(
                  icon: Icons.local_hospital_outlined,
                  activeIcon: Icons.local_hospital,
                  label: 'Vets',
                ),
                ShellNavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: 'Profile',
                ),
              ],
              centerLabel: 'Add Pet',
              onCenterTap: () {
                centerPressed = true;
              },
            ),
          ),
        );

        expect(find.text('Home Screen'), findsOneWidget);

        await tester.tap(find.text('My Pets'));
        await tester.pumpAndSettle();
        expect(find.text('Pets Screen'), findsOneWidget);

        await tester.tap(find.text('Vets'));
        await tester.pumpAndSettle();
        expect(find.text('Vets Screen'), findsOneWidget);

        await tester.tap(find.text('Profile'));
        await tester.pumpAndSettle();
        expect(find.text('Profile Screen'), findsOneWidget);

        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();
        expect(centerPressed, isTrue);

        await tester.tap(find.text('Home'));
        await tester.pumpAndSettle();
        expect(find.text('Home Screen'), findsOneWidget);
      });
}