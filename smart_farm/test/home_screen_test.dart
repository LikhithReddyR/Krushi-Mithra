import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_farm/screens/home_screen.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/services/weather_service.dart';
import 'package:smart_farm/theme/app_theme.dart';

void main() {
  testWidgets('HomeScreen renders personalized greeting, shimmer loading, and updated Quick Actions',
      (WidgetTester tester) async {
    // Provide a standard phone screen size (390 x 844, typical modern phone)
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    AuthService.userNameNotifier.value = 'Farmer';

    final weatherService = WeatherService();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<WeatherService>.value(value: weatherService),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          home: const HomeScreen(),
        ),
      ),
    );

    // Initial pump
    await tester.pump();

    // 1. Verify dynamic personalized greeting fallback and standalone full name
    expect(find.textContaining('Namaste,'), findsOneWidget);
    expect(find.text('Farmer'), findsOneWidget);

    // Dynamic name update displays full name distinctly
    AuthService.userNameNotifier.value = 'Likhith Reddy';
    await tester.pump();
    expect(find.text('Likhith Reddy'), findsOneWidget);
    expect(find.textContaining('Namaste,'), findsOneWidget);

    // 2. Verify search icon button exists in AppBar actions (collapsed search bar)
    expect(find.byIcon(Icons.search), findsOneWidget);

    // 3. Verify weather card uses Shimmer while weather data is loading
    expect(find.byType(Shimmer), findsOneWidget);

    // 4. Verify "Govt Schemes" tile is present in the Quick Actions grid
    expect(find.text('Govt Schemes'), findsOneWidget);

    // 5. Verify "My Crops" tile has been removed from Quick Actions
    expect(find.text('My Crops'), findsNothing);

    // 6. Verify "Hire Machinery" uses tractor icon (Icons.agriculture)
    expect(find.byIcon(Icons.agriculture), findsOneWidget);

    // 7. Verify Hero Scan banner is still present
    expect(find.text('Scan Crop'), findsOneWidget);

    // 8. Verify Mascot FAB is present
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });
}
