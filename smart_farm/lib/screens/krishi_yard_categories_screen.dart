import 'package:flutter/material.dart';
import 'package:smart_farm/data/mock_machinery_data.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/screens/cart_screen.dart';
import 'package:smart_farm/screens/krishi_yard_variants_screen.dart';
import 'package:smart_farm/services/cart_service.dart';
import 'package:smart_farm/services/machinery_location_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/widgets/machinery_cards.dart';

class KrishiYardCategoriesScreen extends StatefulWidget {
  final String? initialLocation;

  const KrishiYardCategoriesScreen({
    super.key,
    this.initialLocation,
  });

  @override
  State<KrishiYardCategoriesScreen> createState() =>
      _KrishiYardCategoriesScreenState();
}

class _KrishiYardCategoriesScreenState extends State<KrishiYardCategoriesScreen> {
  static const Color orangeAccent = Color(0xFFF5A623);

  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  final List<String> _popularLocations = [
    'Hyderabad',
    'Bengaluru',
    'Warangal',
    'Khammam',
    'Vijayawada',
    'Guntur',
    'Raichur',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialLocation != null && widget.initialLocation!.isNotEmpty) {
      MachineryLocationService.instance.setLocation(widget.initialLocation!);
    } else {
      // Auto-detect current location
      MachineryLocationService.instance.detectCurrentLocation();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<MachineCategory> get _filteredCategories {
    if (_searchQuery.trim().isEmpty) {
      return MockMachineryData.categories;
    }
    final q = _searchQuery.toLowerCase().trim();
    return MockMachineryData.categories.where((cat) {
      final nameMatches = cat.name.toLowerCase().contains(q) ||
          cat.localizedName.toLowerCase().contains(q);
      final descMatches =
          cat.description != null && cat.description!.toLowerCase().contains(q);
      final variantMatches = cat.variants.any((v) =>
          v.label.toLowerCase().contains(q) ||
          v.localizedLabel.toLowerCase().contains(q));
      return nameMatches || descMatches || variantMatches;
    }).toList();
  }

  void _showLocationPicker() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sheetBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtextColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    showModalBottomSheet(
      context: context,
      backgroundColor: sheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final locService = MachineryLocationService.instance;
            final currentLocation = locService.currentLocation;

            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    TranslationService.translate('select_machinery_location'),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    TranslationService.translate('select_location_desc'),
                    style: TextStyle(fontSize: 12, color: subtextColor),
                  ),
                  const SizedBox(height: 12),

                  // "Use Current GPS Location" button
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () async {
                      setSheetState(() {});
                      final detected = await locService.detectCurrentLocation(force: true);
                      if (context.mounted) {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${TranslationService.translate('location_updated_to')} $detected'),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: orangeAccent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: orangeAccent.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.my_location, color: orangeAccent, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  TranslationService.translate('use_current_location'),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: orangeAccent,
                                  ),
                                ),
                                Text(
                                  TranslationService.translate('gps_auto_detection'),
                                  style: TextStyle(fontSize: 11, color: subtextColor),
                                ),
                              ],
                            ),
                          ),
                          ValueListenableBuilder<bool>(
                            valueListenable: locService.isDetectingLocation,
                            builder: (context, isDetecting, _) {
                              if (isDetecting) {
                                return const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: orangeAccent,
                                  ),
                                );
                              }
                              return const Icon(Icons.arrow_forward_ios, size: 12, color: orangeAccent);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 6),

                  ..._popularLocations.map((loc) {
                    final isSelected = loc == currentLocation;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.location_city,
                        color: isSelected ? orangeAccent : (isDark ? Colors.white38 : const Color(0xFF94A3B8)),
                      ),
                      title: Text(
                        loc,
                        style: TextStyle(
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? orangeAccent
                              : textColor,
                        ),
                      ),
                      trailing: isSelected
                          ? const Icon(Icons.check_circle, color: orangeAccent)
                          : null,
                      onTap: () {
                        locService.setLocation(loc);
                        Navigator.pop(ctx);
                      },
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final categories = _filteredCategories;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Balanced dark/light mode palette
    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF5F6F8);
    final appBarBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF2E7D32);
    final topSearchContainerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final searchInputBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final headerTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF475569);
    final searchHintColor = isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLang, _) {
        return ValueListenableBuilder<String>(
          valueListenable: MachineryLocationService.instance.currentLocationNotifier,
          builder: (context, currentLocation, _) {
            final locFormatted = currentLang == 'ಕನ್ನಡ' || currentLang == 'हिंदी'
                ? '$currentLocation ${TranslationService.translate('in_location')}'
                : '${TranslationService.translate('in_location')} $currentLocation';

            return Scaffold(
              backgroundColor: scaffoldBg,
              appBar: AppBar(
                backgroundColor: appBarBg,
                elevation: 0,
                foregroundColor: Colors.white,
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      TranslationService.translate('machinery_for_rent'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    GestureDetector(
                      onTap: _showLocationPicker,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.location_on, size: 12, color: Color(0xFFFDE68A)),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              locFormatted,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.white70,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 16, color: Colors.white70),
                        ],
                      ),
                    ),
                  ],
                ),
                actions: [
                  // Live Cart Badge
                  AnimatedBuilder(
                    animation: CartService.instance,
                    builder: (context, child) {
                      final count = CartService.instance.totalItems;
                      return Stack(
                        alignment: Alignment.center,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.shopping_bag_outlined, color: Colors.white),
                            tooltip: 'Cart',
                            onPressed: () {
                              Navigator.push(
                                context,
                                FastPageRoute(page: const CartScreen()),
                              );
                            },
                          ),
                          if (count > 0)
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: orangeAccent,
                                  shape: BoxShape.circle,
                                ),
                                constraints: const BoxConstraints(
                                  minWidth: 16,
                                  minHeight: 16,
                                ),
                                child: Text(
                                  '$count',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ),
              body: Column(
                children: [
                  // Search & Filter Header (toned down, dark-mode aware)
                  Container(
                    color: topSearchContainerBg,
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: searchInputBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.04),
                        ),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (val) {
                          setState(() {
                            _searchQuery = val;
                          });
                        },
                        style: TextStyle(
                          fontSize: 13,
                          color: isDark ? Colors.white : const Color(0xFF1E293B),
                        ),
                        decoration: InputDecoration(
                          hintText: TranslationService.translate('search_machinery_hint'),
                          hintStyle: TextStyle(fontSize: 13, color: searchHintColor),
                          prefixIcon: Icon(Icons.search, size: 20, color: searchHintColor),
                          suffixIcon: _searchQuery.isNotEmpty
                              ? IconButton(
                                  icon: Icon(Icons.clear, size: 18, color: searchHintColor),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {
                                      _searchQuery = '';
                                    });
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ),

                  // Categories Counter & Info Strip
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${categories.length} ${TranslationService.translate('machinery_categories')}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: headerTextColor,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.verified, size: 12, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 4),
                              Text(
                                TranslationService.translate('available_for_rent'),
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2E7D32),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Category Cards List
                  Expanded(
                    child: categories.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 56,
                                  color: isDark ? Colors.white24 : Colors.grey.shade400,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  '${TranslationService.translate('no_machinery_found')} "$_searchQuery"',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.only(top: 4, bottom: 24),
                            itemCount: categories.length,
                            itemBuilder: (context, index) {
                              final category = categories[index];
                          return MachineCategoryCard(
                            category: category,
                            onTap: () {
                              Navigator.push(
                                context,
                                FastPageRoute(
                                  page: KrishiYardVariantsScreen(
                                    category: category,
                                    location: currentLocation,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  },
);
}
}
