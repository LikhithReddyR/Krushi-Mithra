import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import 'package:smart_farm/screens/scanner_screen.dart';
import 'package:smart_farm/screens/mandi_screen.dart';
import 'package:smart_farm/screens/sell_screen.dart';
import 'package:smart_farm/screens/rent_screen.dart';
import 'package:smart_farm/screens/weather_screen.dart';
import 'package:smart_farm/screens/shop_screen.dart';
import 'package:smart_farm/screens/profile_screen.dart';
import 'package:smart_farm/screens/soil_moisture_predictor_screen.dart';
import 'package:smart_farm/screens/notifications_screen.dart';
import 'package:smart_farm/screens/govt_schemes_screen.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/services/weather_service.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/screens/chatbot_screen.dart';
import 'package:smart_farm/widgets/animated_weather_icon.dart';
import 'package:smart_farm/screens/reminders_screen.dart';
import 'package:smart_farm/screens/videos_screen.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/screens/my_crops_screen.dart';
import 'package:smart_farm/screens/locate_farm_screen.dart';
import 'package:smart_farm/screens/language_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _userName = 'Farmer';

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  Future<void> _loadUserName() async {
    final name = await AuthService.getUserName();
    if (mounted && name != null && name.trim().isNotEmpty) {
      setState(() {
        _userName = name.trim();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, lang, child) {
        final weatherSvc = context.watch<WeatherService>();
        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 62,
            leadingWidth: 48,
            titleSpacing: 8,
            leading: Padding(
              padding: const EdgeInsets.only(left: 12.0, top: 11.0, bottom: 11.0, right: 2.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8.0),
                child: Image.asset('assets/images/logo.png', fit: BoxFit.cover),
              ),
            ),
            // Dynamic personalized greeting with ample space for full user name
            title: ValueListenableBuilder<String>(
              valueListenable: AuthService.userNameNotifier,
              builder: (context, userName, _) {
                final displayName = userName.trim().isEmpty ? _userName : userName.trim();
                return Tooltip(
                  message: '${TranslationService.translate('namaste')}, $displayName',
                  child: InkWell(
                    onTap: () {
                      Navigator.push(
                        context,
                        FastPageRoute(page: const ProfileScreen()),
                      );
                    },
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 2.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${TranslationService.translate('namaste')},',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? const Color(0xFFCBD5E1) : Colors.white.withValues(alpha: 0.85),
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Text('🙏', style: TextStyle(fontSize: 11)),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            displayName,
                            style: TextStyle(
                              fontSize: displayName.length > 20
                                  ? 14.5
                                  : (displayName.length > 15 ? 15.5 : 17.5),
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.2,
                              color: isDark ? const Color(0xFFF8FAFC) : Colors.white,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.translate_rounded, size: 21),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                splashRadius: 20,
                tooltip: TranslationService.translate('change_language'),
                onPressed: () {
                  LanguageSelectionScreen.showLanguageBottomSheet(context);
                },
              ),
              // Collapsed Search Bar icon button next to notifications
              IconButton(
                icon: const Icon(Icons.search, size: 23),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                splashRadius: 20,
                tooltip: TranslationService.translate('search'),
                onPressed: () {
                  showSearch(context: context, delegate: AppSearchDelegate());
                },
              ),
              IconButton(
                icon: const Icon(Icons.notifications_outlined, size: 23),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                splashRadius: 20,
                tooltip: 'Notifications',
                onPressed: () {
                  Navigator.push(
                    context,
                    FastPageRoute(page: const NotificationsScreen()),
                  );
                },
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            // Extra bottom padding ensures content comfortably clears the mascot FAB
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 96),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Weather Card with Shimmer skeleton while in-flight
                _buildWeatherCard(weatherSvc, context),
                const SizedBox(height: 14),

                // Daily Advisory Tip card (occupies space freed up by header search collapse)
                _buildDailyAdvisoryCard(context),
                const SizedBox(height: 14),

                // Hero Scan Banner (unchanged, high-visibility crop scanner)
                _buildScanCard(context),
                const SizedBox(height: 18),

                // Compact Quick Actions Grid (childAspectRatio adjusted for 2 visible rows without scroll)
                _buildFunctionGrid(context),
              ],
            ),
          ),
          // Mascot FAB anchored clearly above bottom nav bar without grid overlap
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          floatingActionButton: Padding(
            padding: const EdgeInsets.only(bottom: 8.0, right: 2.0),
            child: SafeArea(
              child: FloatingActionButton(
                heroTag: 'home_mascot_fab',
                backgroundColor: Theme.of(context).primaryColor,
                elevation: 4,
                tooltip: 'Ask Raitha Bandhu AI',
                onPressed: () {
                  Navigator.push(context, FastPageRoute(page: const ChatbotScreen()));
                },
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.asset('assets/images/raitha_bandhu_icon.png'),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Weather Card with shimmer loading skeleton
  Widget _buildWeatherCard(WeatherService svc, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final w = svc.weatherData;
    // Only show shimmer if we don't have weather data yet (instant cached render)
    final bool isLoading = w == null;

    final shimmerBase = isDark ? const Color(0xFF334155) : Colors.grey.shade300;
    final shimmerHighlight = isDark ? const Color(0xFF475569) : Colors.grey.shade100;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: isLoading
            ? Shimmer.fromColors(
                baseColor: shimmerBase,
                highlightColor: shimmerHighlight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top row: Temperature skeleton & Icon placeholder (no static sun icon)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          width: 90,
                          height: 38,
                          decoration: BoxDecoration(
                            color: shimmerBase,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: shimmerBase,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    // Condition placeholder
                    Container(
                      width: 140,
                      height: 14,
                      decoration: BoxDecoration(
                        color: shimmerBase,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Metrics row placeholders (Humidity, Wind, Rain)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _shimmerMetricPlaceholder(shimmerBase),
                        _shimmerMetricPlaceholder(shimmerBase),
                        _shimmerMetricPlaceholder(shimmerBase),
                      ],
                    ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${w.temperature.round()}°C',
                        style: TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          color: WeatherService.iconColorForCode(w.weatherCode),
                        ),
                      ),
                      // Only rendered once real data has loaded
                      AnimatedWeatherIcon(
                        icon: WeatherService.codeToIcon(w.weatherCode),
                        color: WeatherService.iconColorForCode(w.weatherCode),
                        size: 44,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    w.condition,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _weatherMetric(
                        TranslationService.translate('humidity'),
                        '${w.humidity.round()}%',
                        Icons.water_drop,
                        context,
                      ),
                      _weatherMetric(
                        TranslationService.translate('wind'),
                        '${w.windSpeed.round()} km/h',
                        Icons.air,
                        context,
                      ),
                      _weatherMetric(
                        TranslationService.translate('rainfall'),
                        '${w.rainfall.toStringAsFixed(1)} mm',
                        Icons.umbrella,
                        context,
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _shimmerMetricPlaceholder(Color baseColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 50,
          height: 14,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          width: 60,
          height: 10,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
      ],
    );
  }

  Widget _weatherMetric(String label, String value, IconData icon, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // WCAG AAA outdoor contrast compliant colors
    final labelColor = isDark
        ? const Color(0xFFCBD5E1) // Slate 300 (7.6:1 against dark navy)
        : const Color(0xFF334155); // Slate 700 (8.9:1 against white)

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Theme.of(context).primaryColor),
            const SizedBox(width: 4),
            Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Theme.of(context).textTheme.bodyLarge?.color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          label.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: labelColor,
          ),
        ),
      ],
    );
  }

  /// Daily Advisory Tip card inserted in place of full-width search bar
  Widget _buildDailyAdvisoryCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFBBF7D0),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.tips_and_updates, size: 18, color: Theme.of(context).primaryColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.25,
                  color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF166534),
                ),
                children: [
                  TextSpan(
                    text: TranslationService.translate('farm_tip'),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(
                    text: TranslationService.translate('farm_tip_desc'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Hero Scan Card
  Widget _buildScanCard(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: () {
        Navigator.push(context, FastPageRoute(page: const ScannerScreen()));
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E3A2B) : Theme.of(context).primaryColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black38 : Theme.of(context).primaryColor).withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Icon(Icons.camera_alt, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TranslationService.translate('scan_crop'),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    TranslationService.translate('ai_analysis_desc'),
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12.5,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }

  /// Quick Actions Grid
  Widget _buildFunctionGrid(BuildContext context) {
    // 1. "My Crops" icon fixed to Icons.eco (leaf/plant) instead of tractor.
    // 2. Duplicate "Scan Crop" removed and replaced with "Govt Schemes" (wired to GovtSchemesScreen).
    // 3. Tractor icon Icons.agriculture reserved exclusively for Hire Machinery.
    final items = [
      {
        'title': 'my_crops',
        'icon': Icons.eco, // Fixed: leaf/plant icon
        'color': Colors.green.shade100,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const MyCropsScreen()));
        }
      },
      {
        'title': 'govt_schemes', // Replaced duplicate "scan_crop"
        'icon': Icons.account_balance,
        'color': Colors.amber.shade100,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const GovtSchemesScreen()));
        }
      },
      {
        'title': 'sell_crops',
        'icon': Icons.storefront,
        'color': Colors.orange.shade50,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const MandiScreen(initialIndex: 1)));
        }
      },
      {
        'title': 'hire_machinery',
        'icon': Icons.agriculture, // Reserved for vehicle & machinery rental
        'color': Colors.blue.shade50,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const RentScreen()));
        }
      },
      {
        'title': 'check_prices',
        'icon': Icons.trending_up,
        'color': Colors.purple.shade50,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const MandiScreen(initialIndex: 0)));
        }
      },
      {
        'title': 'reminders',
        'icon': Icons.alarm,
        'color': Colors.teal.shade50,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const RemindersScreen()));
        }
      },
      {
        'title': 'locate_farm',
        'icon': Icons.map_rounded,
        'color': const Color(0xFFDCFCE7),
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const LocateFarmScreen()));
        }
      },
      {
        'title': 'watch_videos',
        'icon': Icons.play_circle_fill,
        'color': Colors.red.shade50,
        'onTap': () {
          Navigator.push(context, FastPageRoute(page: const VideosScreen()));
        }
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                TranslationService.translate('quick_actions'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2E7D32),
                  letterSpacing: 0.5,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              TranslationService.translate('swipe_to_explore'),
              style: const TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          itemCount: items.length,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 1.7,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final baseColor = item['color'] as Color;

            return InkWell(
              onTap: item['onTap'] as void Function()?,
              borderRadius: BorderRadius.circular(16),
              splashColor: Theme.of(context).colorScheme.secondary.withValues(alpha: 0.2),
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      isDark ? Theme.of(context).colorScheme.surface : baseColor,
                      isDark
                          ? Theme.of(context).colorScheme.surface
                          : Theme.of(context).colorScheme.secondary.withValues(alpha: 0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.04),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: isDark ? Colors.black26 : baseColor.withValues(alpha: 0.16),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isDark ? Theme.of(context).scaffoldBackgroundColor : Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: isDark ? Colors.black26 : Colors.black.withValues(alpha: 0.05),
                            blurRadius: 6,
                            spreadRadius: 1,
                          ),
                        ],
                      ),
                      child: Icon(
                        item['icon'] as IconData,
                        color: Theme.of(context).primaryColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        TranslationService.translate(item['title'] as String),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                          letterSpacing: 0.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// Search Delegate for features search
class AppSearchDelegate extends SearchDelegate {
  final List<Map<String, dynamic>> searchItems = [
    {
      'title': 'My Crops Tracking',
      'icon': Icons.eco, // Updated to plant icon
      'screen': const MyCropsScreen()
    },
    {
      'title': 'Government Schemes',
      'icon': Icons.account_balance,
      'screen': const GovtSchemesScreen()
    },
    {
      'title': 'Weather Forecast',
      'icon': Icons.wb_sunny,
      'screen': const WeatherScreen()
    },
    {
      'title': 'Scan Crop Disease',
      'icon': Icons.camera_alt,
      'screen': const ScannerScreen()
    },
    {
      'title': 'Sell Crops (Mandi)',
      'icon': Icons.storefront,
      'screen': const SellScreen()
    },
    {
      'title': 'Check Market Prices',
      'icon': Icons.trending_up,
      'screen': const MandiScreen(initialIndex: 0)
    },
    {
      'title': 'Hire Machinery & Tractors',
      'icon': Icons.agriculture,
      'screen': const RentScreen()
    },
    {
      'title': 'Soil Moisture Predictor',
      'icon': Icons.shower,
      'screen': const SoilMoisturePredictorScreen()
    },
    {
      'title': 'Shop (Buy inputs & pesticides)',
      'icon': Icons.shopping_cart,
      'screen': const ShopScreen()
    },
    {
      'title': 'Profile & Farm Details',
      'icon': Icons.person,
      'screen': const ProfileScreen()
    },
    {
      'title': 'Reminders',
      'icon': Icons.alarm,
      'screen': const RemindersScreen()
    },
    {
      'title': 'Locate My Farm (GPS Mapping)',
      'icon': Icons.map,
      'screen': const LocateFarmScreen()
    },
    {
      'title': 'Farming Videos & Tutorials',
      'icon': Icons.play_circle_fill,
      'screen': const VideosScreen()
    },
  ];

  @override
  String get searchFieldLabel => TranslationService.translate('search');

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear, color: Colors.grey),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildList(context);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildList(context);
  }

  Widget _buildList(BuildContext context) {
    final suggestions = searchItems.where((item) {
      return (item['title'] as String).toLowerCase().contains(query.toLowerCase());
    }).toList();

    if (suggestions.isEmpty) {
      return const Center(child: Text('No features found', style: TextStyle(color: Colors.grey)));
    }

    return ListView.builder(
      itemCount: suggestions.length,
      itemBuilder: (context, index) {
        final item = suggestions[index];
        return ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(item['icon'] as IconData, color: Theme.of(context).primaryColor, size: 20),
          ),
          title: Text(item['title'] as String, style: const TextStyle(fontWeight: FontWeight.w500)),
          onTap: () {
            close(context, null);
            Navigator.push(
              context,
              FastPageRoute(page: item['screen'] as Widget),
            );
          },
        );
      },
    );
  }
}
