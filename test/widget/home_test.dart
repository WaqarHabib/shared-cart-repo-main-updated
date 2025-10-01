import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jidlopodnos/shared/models/user_model.dart';
import 'package:jidlopodnos/pages/home/home.dart';
import 'package:jidlopodnos/shared/providers/addresses_provider.dart';
import 'package:jidlopodnos/shared/services/auth_service.dart';
import 'package:jidlopodnos/shared/providers/cart_provider_old.dart';
import 'package:jidlopodnos/shared/providers/order_provider.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Home page should render with bottom navigation bar',
      (WidgetTester tester) async {
    // Create the widget by telling the tester to build it
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => UserModel()),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(
                create: (_) => AddressProvider(authService: AuthService())),
            ChangeNotifierProvider(create: (_) => OrderProvider()),
            Provider<AuthService>(create: (_) => AuthService()),
          ],
          child: const Home(),
        ),
      ),
    );

    // Wait for any animations to complete
    await tester.pumpAndSettle();

    // Verify that the bottom navigation bar is present
    expect(find.byType(BottomNavigationBar), findsOneWidget);
  });

  testWidgets('Home page should have 4 navigation items',
      (WidgetTester tester) async {
    // Create the widget by telling the tester to build it
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => UserModel()),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(
                create: (_) => AddressProvider(authService: AuthService())),
            ChangeNotifierProvider(create: (_) => OrderProvider()),
            Provider<AuthService>(create: (_) => AuthService()),
          ],
          child: const Home(),
        ),
      ),
    );

    // Wait for any animations to complete
    await tester.pumpAndSettle();

    // Find the navigation items
    final navItems = find.byType(BottomNavigationBarItem);

    // Verify that there are 4 navigation items
    expect(navItems, findsNWidgets(4));
  });

  testWidgets('Tapping navigation items should change pages',
      (WidgetTester tester) async {
    // Create the widget by telling the tester to build it
    await tester.pumpWidget(
      MaterialApp(
        home: MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => UserModel()),
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(
                create: (_) => AddressProvider(authService: AuthService())),
            ChangeNotifierProvider(create: (_) => OrderProvider()),
            Provider<AuthService>(create: (_) => AuthService()),
          ],
          child: const Home(),
        ),
      ),
    );

    // Wait for any animations to complete
    await tester.pumpAndSettle();

    // Verify that we're on the first page (HomePage)
    expect(find.byKey(const PageStorageKey('HomePage')), findsOneWidget);

    // Tap the second navigation item (Orders)
    await tester.tap(find.byType(BottomNavigationBarItem).at(1));
    await tester.pumpAndSettle();

    // Verify that we're now on the second page (OrderHistoryPage)
    expect(
        find.byKey(const PageStorageKey('OrderHistoryPage')), findsOneWidget);
  });
}
