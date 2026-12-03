import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:smart_farm/screens/get_started_screen.dart';
import 'package:smart_farm/screens/home_screen.dart';

import 'package:smart_farm/screens/profile_screen.dart';
import 'package:smart_farm/screens/shop_screen.dart';
import 'package:smart_farm/screens/weather_screen.dart';
import 'package:smart_farm/screens/scanner_screen.dart';
import 'package:smart_farm/screens/soil_moisture_predictor_screen.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:provider/provider.dart';
import 'package:smart_farm/services/theme_service.dart';
import 'package:smart_farm/services/weather_service.dart';
import 'package:smart_farm/theme/app_theme.dart';
import 'package:smart_farm/widgets/farm_loader.dart';
import 'package:smart_farm/services/push_notification_service.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/services/cdn_image_service.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Memory optimization: Clamp image cache limits to prevent Out-Of-Memory (OOM) on budget devices (2GB-3GB RAM)
  PaintingBinding.instance.imageCache.maximumSize = 100;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 40 * 1024 * 1024; // 40 MB max

  // Universal UI Safety: Graceful error fallback prevents crash/red screen on unusual display sizes
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Material(
      color: Colors.transparent,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.eco_rounded, color: Color(0xFF8B9467), size: 36),
              SizedBox(height: 8),
              Text(
                'Krushi Mithra is loading smoothly...',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  };
  
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: "AIzaSyA_TKpjk8D3vrqjkA5uoQLzSc3QUnbsplc",
      authDomain: "soil-e7d41.firebaseapp.com",
      projectId: "soil-e7d41",
      storageBucket: "soil-e7d41.firebasestorage.app",
      messagingSenderId: "585603348069",
      appId: "1:585603348069:android:a3fa12276959182284388c",
      databaseURL: "https://soil-e7d41-default-rtdb.asia-southeast1.firebasedatabase.app",
    ),
  );
  
  await AuthService.getUserName();
  await TranslationService.init();
  await PushNotificationService().initialize();
  CdnImageService.instance.initialize();
  await WeatherService.initCache();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeService()),
        ChangeNotifierProvider(create: (_) => WeatherService()),
      ],
      child: const SmartFarmApp(),
    ),
  );
}

class SmartFarmApp extends StatelessWidget {
  const SmartFarmApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeService = Provider.of<ThemeService>(context);
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLanguage, _) {
        return MaterialApp(
          key: ValueKey('smart_farm_$currentLanguage'),
          title: 'Krushi Mithra',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeService.themeMode,
          builder: (context, child) {
            // Globally reduce text scale so fonts fit smaller screens well
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(0.95),
              ),
              child: child!,
            );
          },
          home: const AuthGate(),
        );
      },
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(body: Center(child: FarmLoader(size: 80, color: Color(0xFF8B9467))));
        }
        if (snapshot.hasData && snapshot.data != null) {
          return const MainScreen(); // Logged in via Firebase
        }
        
        // Check persistent local session from SharedPreferences
        return FutureBuilder<bool>(
          future: AuthService.isLoggedIn(),
          builder: (context, sessionSnapshot) {
            if (sessionSnapshot.connectionState == ConnectionState.waiting) {
              return const Scaffold(body: Center(child: FarmLoader(size: 80, color: Color(0xFF8B9467))));
            }
            if (sessionSnapshot.data == true) {
              return const MainScreen(); // Logged in via persistent session
            }
            return const GetStartedScreen(); // Not logged in
          },
        );
      },
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;
  late List<Widget> _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = [
      const HomeScreen(),
      const WeatherScreen(),
      const ScannerScreen(),
      const SoilMoisturePredictorScreen(),
      const ShopScreen(),
      const ProfileScreen(),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, lang, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          body: IndexedStack(
            index: _selectedIndex,
            children: _tabs,
          ),
      bottomNavigationBar: Container(
        height: 80,
        decoration: BoxDecoration(
          color: isDark ? Theme.of(context).colorScheme.surface : const Color(0xFFF5F2EA),
          border: Border(
            top: BorderSide(
              color: isDark ? Colors.white12 : const Color(0x33C9B6A3),
            ),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _NavBarItem(
                        icon: Icons.home,
                        label: TranslationService.translate('home'),
                        isSelected: _selectedIndex == 0,
                        onTap: () => setState(() => _selectedIndex = 0),
                      ),
                      _NavBarItem(
                        icon: Icons.wb_sunny,
                        label: TranslationService.translate('weather'),
                        isSelected: _selectedIndex == 1,
                        onTap: () => setState(() => _selectedIndex = 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 80),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _NavBarItem(
                        icon: Icons.shower,
                        label: TranslationService.translate('predict'),
                        isSelected: _selectedIndex == 3,
                        onTap: () => setState(() => _selectedIndex = 3),
                      ),
                      _NavBarItem(
                        icon: Icons.storefront,
                        label: TranslationService.translate('shop'),
                        isSelected: _selectedIndex == 4,
                        onTap: () => setState(() => _selectedIndex = 4),
                      ),
                      _NavBarItem(
                        icon: Icons.person,
                        label: TranslationService.translate('profile'),
                        isSelected: _selectedIndex == 5,
                        onTap: () => setState(() => _selectedIndex = 5),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            _NavBarScanItem(onTap: () {
              Navigator.push(context, FastPageRoute(page: const ScannerScreen()));
            }),
          ],
        ),
      ),
    );
      },
    );
  }
}



class _NavBarItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavBarItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.isSelected = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? const Color(0xFF8B9467) : (isDark ? Colors.white60 : const Color(0x993D3D3D)),
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? const Color(0xFF8B9467) : (isDark ? Colors.white60 : const Color(0x993D3D3D)),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavBarScanItem extends StatelessWidget {
  final VoidCallback onTap;

  const _NavBarScanItem({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0x338B9467), // earth-olive/20
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(
                Icons.center_focus_strong,
                color: Color(0xFF8B9467),
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              TranslationService.translate('scan'),
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Color(0xFF8B9467),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


