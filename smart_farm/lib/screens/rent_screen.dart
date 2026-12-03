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
import 'package:smart_farm/widgets/machinery_booking_schedule_sheet.dart';

class RentScreen extends StatefulWidget {
  final String? initialCategoryId;

  const RentScreen({super.key, this.initialCategoryId});

  @override
  State<RentScreen> createState() => _RentScreenState();
}

class _RentScreenState extends State<RentScreen> {
  static const Color orangeAccent = Color(0xFFF5A623);

  String _selectedCategoryId = 'all'; // 'all' or category id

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
    if (widget.initialCategoryId != null) {
      _selectedCategoryId = widget.initialCategoryId!;
    }
    // Auto-detect current GPS location
    MachineryLocationService.instance.detectCurrentLocation();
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
                    TranslationService.translate('select_rental_location'),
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

  void _showBookingScheduleSheet(MachineVariant variant, MachineCategory category, String currentLocation) {
    MachineryBookingScheduleSheet.show(
      context: context,
      variant: variant,
      category: category,
      currentLocation: currentLocation,
    );
  }



  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final appBarBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF2E7D32);
    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final topChipsContainerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final allCategories = MockMachineryData.categories;

    MachineCategory? activeCategory;
    if (_selectedCategoryId != 'all') {
      activeCategory = allCategories.firstWhere(
        (c) => c.id == _selectedCategoryId,
        orElse: () => allCategories.first,
      );
    }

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
                      TranslationService.translate('rental_machinery'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: Colors.white),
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
                                fontWeight: FontWeight.w500,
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
                  // Category Selector Filter Chips (Toned down in dark mode)
                  Container(
                    color: topChipsContainerBg,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: SizedBox(
                      height: 38,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: allCategories.length + 1,
                        separatorBuilder: (context, i) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final isAll = index == 0;
                          final isSelected = isAll
                              ? _selectedCategoryId == 'all'
                              : _selectedCategoryId == allCategories[index - 1].id;
                          final label = isAll
                              ? TranslationService.translate('all_categories')
                              : allCategories[index - 1].localizedName;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCategoryId = isAll ? 'all' : allCategories[index - 1].id;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? orangeAccent
                                    : (isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9)),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected ? orangeAccent : (isDark ? Colors.white12 : Colors.transparent),
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  label,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569)),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Content Area
                  Expanded(
                    child: _selectedCategoryId == 'all'
                        ? _buildAllCategoriesView(allCategories, currentLocation, isDark)
                        : _buildSingleCategoryView(activeCategory!, currentLocation, isDark),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  // View for all categories (Category cards + featured items)
  Widget _buildAllCategoriesView(List<MachineCategory> categories, String currentLocation, bool isDark) {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  '${categories.length} ${TranslationService.translate('machinery_categories')}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.verified, size: 14, color: Color(0xFF2E7D32)),
                  const SizedBox(width: 4),
                  Text(
                    TranslationService.translate('available_for_rent'),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // List of all 8 categories
        ...categories.map((cat) {
          return MachineCategoryCard(
            category: cat,
            onTap: () {
              Navigator.push(
                context,
                FastPageRoute(
                  page: KrishiYardVariantsScreen(
                    category: cat,
                    location: currentLocation,
                  ),
                ),
              );
            },
          );
        }),
      ],
    );
  }

  // View for a selected single category (matching the PDF screenshots)
  Widget _buildSingleCategoryView(MachineCategory category, String currentLocation, bool isDark) {
    final lang = TranslationService.currentLanguage.value;
    final categoryHeaderTitle = lang == 'ಕನ್ನಡ'
        ? '$currentLocation ${TranslationService.translate('in_location')} ${category.localizedName} ${TranslationService.translate('for_rent_in')}'
        : (lang == 'हिंदी'
            ? '$currentLocation ${TranslationService.translate('in_location')} ${category.localizedName} ${TranslationService.translate('for_rent_in')}'
            : '${category.localizedName} for rent in $currentLocation');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header from PDF (e.g. "Road Rollers for rent in Hyderabad")
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  categoryHeaderTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B),
                    letterSpacing: -0.2,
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
                child: Text(
                  '${category.variants.length} ${TranslationService.translate('available_count')}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E7D32),
                  ),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.only(top: 4, bottom: 24),
            itemCount: category.variants.length,
            itemBuilder: (context, index) {
              final variant = category.variants[index];
              return MachineVariantCard(
                variant: variant,
                actionLabel: 'Book Now',
                onBook: () => _showBookingScheduleSheet(variant, category, currentLocation),
                onAddToCart: () => _showBookingScheduleSheet(variant, category, currentLocation),
                onTap: () => _showBookingScheduleSheet(variant, category, currentLocation),
              );
            },
          ),
        ),
      ],
    );
  }
}
