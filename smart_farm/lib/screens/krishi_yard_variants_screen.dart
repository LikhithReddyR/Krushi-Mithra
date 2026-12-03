import 'package:flutter/material.dart';
import 'package:smart_farm/data/mock_machinery_data.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/screens/cart_screen.dart';
import 'package:smart_farm/services/cart_service.dart';
import 'package:smart_farm/services/machinery_location_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';
import 'package:smart_farm/widgets/machinery_cards.dart';
import 'package:smart_farm/widgets/machinery_booking_schedule_sheet.dart';

class KrishiYardVariantsScreen extends StatefulWidget {
  final MachineCategory category;
  final String? location;

  const KrishiYardVariantsScreen({
    super.key,
    required this.category,
    this.location,
  });

  @override
  State<KrishiYardVariantsScreen> createState() => _KrishiYardVariantsScreenState();
}

class _KrishiYardVariantsScreenState extends State<KrishiYardVariantsScreen> {
  static const Color orangeAccent = Color(0xFFF5A623);

  late MachineCategory _selectedCategory;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.category;
    if (widget.location != null && widget.location!.isNotEmpty) {
      MachineryLocationService.instance.setLocation(widget.location!);
    } else {
      MachineryLocationService.instance.detectCurrentLocation();
    }
  }

  void _showBookingScheduleSheet(MachineVariant variant, String currentLocation) {
    MachineryBookingScheduleSheet.show(
      context: context,
      variant: variant,
      category: _selectedCategory,
      currentLocation: currentLocation,
    );
  }

  @override
  Widget build(BuildContext context) {
    final allCategories = MockMachineryData.categories;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final scaffoldBg = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
    final appBarBg = isDark ? const Color(0xFF1E293B) : const Color(0xFF2E7D32);
    final topChipsContainerBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final headerTextColor = isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B);

    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLang, _) {
        return ValueListenableBuilder<String>(
          valueListenable: MachineryLocationService.instance.currentLocationNotifier,
          builder: (context, currentLocation, _) {
            final locFormatted = currentLang == 'ಕನ್ನಡ' || currentLang == 'हिंदी'
                ? '$currentLocation ${TranslationService.translate('in_location')}'
                : '${TranslationService.translate('in_location')} $currentLocation';

            final categoryHeaderTitle = currentLang == 'ಕನ್ನಡ'
                ? '$currentLocation ${TranslationService.translate('in_location')} ${_selectedCategory.localizedName} ${TranslationService.translate('for_rent_in')}'
                : (currentLang == 'हिंदी'
                    ? '$currentLocation ${TranslationService.translate('in_location')} ${_selectedCategory.localizedName} ${TranslationService.translate('for_rent_in')}'
                    : '${_selectedCategory.localizedName} for rent in $currentLocation');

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
                      _selectedCategory.localizedName,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Row(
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
                      ],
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Horizontal Category Switcher Chips (Toned down in dark mode)
                  Container(
                    color: topChipsContainerBg,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: SizedBox(
                      height: 38,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        scrollDirection: Axis.horizontal,
                        itemCount: allCategories.length,
                        separatorBuilder: (context, i) => const SizedBox(width: 8),
                        itemBuilder: (context, index) {
                          final cat = allCategories[index];
                          final isSelected = cat.id == _selectedCategory.id;

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedCategory = cat;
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
                                  cat.localizedName,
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

                  // Exact Header from PDF: e.g. "Road Rollers for rent in Hyderabad"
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
                              color: headerTextColor,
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
                            '${_selectedCategory.variants.length} ${TranslationService.translate('available_count')}',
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

                  // Variants List
                  Expanded(
                    child: _selectedCategory.variants.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.precision_manufacturing_outlined,
                                  size: 56,
                                  color: isDark ? Colors.white24 : Colors.grey.shade400,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  TranslationService.translate('no_machinery_in_category'),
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
                            itemCount: _selectedCategory.variants.length,
                            itemBuilder: (context, index) {
                              final variant = _selectedCategory.variants[index];
                              return MachineVariantCard(
                                variant: variant,
                                actionLabel: TranslationService.translate('book_now'),
                                onBook: () => _showBookingScheduleSheet(variant, currentLocation),
                                onAddToCart: () => _showBookingScheduleSheet(variant, currentLocation),
                                onTap: () => _showBookingScheduleSheet(variant, currentLocation),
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
