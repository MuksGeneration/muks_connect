import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:muks_connect/services/auth_service.dart';
import 'package:muks_connect/services/auth_provider.dart';
import 'package:provider/provider.dart';
import 'package:muks_connect/main.dart' show SplashScreen;

void main() {
  testWidgets('Splash Screen smoke test', (WidgetTester tester) async {
    final authService = AuthService();
    final authProvider = AuthProvider(authService);
    authProvider.initializeAuth();

    // Build the splash screen in a MultiProvider shell.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: authService),
          ChangeNotifierProvider<AuthProvider>.value(value: authProvider),
        ],
        child: MaterialApp(
          home: const SplashScreen(),
          routes: {
            '/onboarding': (context) => const Scaffold(body: Text('Onboarding Mock')),
            '/home': (context) => const Scaffold(body: Text('Home Mock')),
            '/technician-dashboard': (context) => const Scaffold(body: Text('Technician Mock')),
          },
        ),
      ),
    );

    // Verify that the splash screen displays the app title.
    expect(find.text('MUKS CONNECT'), findsOneWidget);

    // Elapse the 2 second delay timer to transition route
    await tester.pump(const Duration(seconds: 2));
    
    // Pump one more frame to finish the navigation transition
    await tester.pumpAndSettle();
  });
}
