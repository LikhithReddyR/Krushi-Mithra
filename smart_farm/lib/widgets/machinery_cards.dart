import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/services/translation_service.dart';

Widget _buildMachineryImage({
  required String path,
  required double width,
  required double height,
  required IconData fallbackIcon,
  required Color iconColor,
  required bool isDark,
}) {
  if (path.startsWith('http://') || path.startsWith('https://')) {
    return CachedNetworkImage(
      imageUrl: path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      fadeInDuration: Duration.zero,
      fadeOutDuration: Duration.zero,
      placeholder: (context, url) => Container(
        width: width,
        height: height,
        color: isDark ? Colors.white10 : const Color(0xFFFFF7ED),
        alignment: Alignment.center,
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2, color: iconColor),
        ),
      ),
      errorWidget: (context, url, error) => Container(
        width: width,
        height: height,
        color: isDark ? Colors.white10 : const Color(0xFFFFF7ED),
        alignment: Alignment.center,
        child: Icon(fallbackIcon, color: iconColor, size: width * 0.42),
      ),
    );
  } else {
    return Image.asset(
      path,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        width: width,
        height: height,
        color: isDark ? Colors.white10 : const Color(0xFFFFF7ED),
        child: Icon(fallbackIcon, color: iconColor, size: width * 0.42),
      ),
    );
  }
}

class MachineCategoryCard extends StatelessWidget {
  final MachineCategory category;
  final VoidCallback onTap;

  const MachineCategoryCard({
    super.key,
    required this.category,
    required this.onTap,
  });

  IconData _getCategoryIcon(String categoryId) {
    switch (categoryId) {
      case 'tractors':
        return Icons.agriculture;
      case 'telescopic-boom-lift':
        return Icons.height;
      case 'road-rollers':
        return Icons.engineering;
      case 'backhoe-loaders':
        return Icons.construction;
      case 'excavators':
        return Icons.hardware;
      case 'mini-excavators':
        return Icons.handyman;
      case 'concrete-transit-mixers':
        return Icons.local_shipping;
      case 'tipper':
        return Icons.fire_truck;
      default:
        return Icons.precision_manufacturing;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = isDark ? Colors.white : const Color(0xFF1E293B);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // Machine thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 82,
                    height: 82,
                    color: isDark ? Colors.white12 : const Color(0xFFF1F5F9),
                    child: _buildMachineryImage(
                      path: category.imageUrl,
                      width: 82,
                      height: 82,
                      fallbackIcon: _getCategoryIcon(category.id),
                      iconColor: const Color(0xFFF5A623),
                      isDark: isDark,
                    ),
                  ),
                ),
                const SizedBox(width: 14),

                // Category Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        category.localizedName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5A623).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '${category.variants.length} ${TranslationService.translate('models_available')}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFFD97706),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (category.variants.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Row(
                            children: [
                              Text(
                                TranslationService.translate('from_price'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                              Text(
                                '₹${NumberFormat('#,##,###').format(category.variants.first.pricePerDay.toInt())}',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
                                  letterSpacing: -0.2,
                                ),
                              ),
                              Text(
                                TranslationService.translate('per_day_unit'),
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      if (category.description != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          category.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Vibrant View CTA Button
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFF5A623), Color(0xFFE67E22)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFF5A623).withValues(alpha: 0.35),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        TranslationService.translate('view_action'),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios,
                        size: 12,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MachineVariantCard extends StatelessWidget {
  final MachineVariant variant;
  final VoidCallback onAddToCart;
  final VoidCallback? onBook;
  final String actionLabel;
  final VoidCallback? onTap;

  const MachineVariantCard({
    super.key,
    required this.variant,
    required this.onAddToCart,
    this.onBook,
    this.actionLabel = 'Book Now',
    this.onTap,
  });

  IconData _getVariantIcon(String categoryId) {
    switch (categoryId) {
      case 'tractors':
        return Icons.agriculture;
      case 'telescopic-boom-lift':
        return Icons.height;
      case 'road-rollers':
        return Icons.engineering;
      case 'backhoe-loaders':
        return Icons.construction;
      case 'excavators':
        return Icons.hardware;
      case 'mini-excavators':
        return Icons.handyman;
      case 'concrete-transit-mixers':
        return Icons.local_shipping;
      case 'tipper':
        return Icons.fire_truck;
      default:
        return Icons.precision_manufacturing;
    }
  }

  @override
  Widget build(BuildContext context) {
    const orangeAccent = Color(0xFFF5A623);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = isDark ? const Color(0xFF1E293B) : Colors.white;
    final titleColor = isDark ? Colors.white : const Color(0xFF1E293B);
    final subtextColor = isDark ? const Color(0xFF94A3B8) : Colors.black54;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.06),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Machine image thumbnail
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 76,
                    height: 76,
                    color: isDark ? Colors.white10 : const Color(0xFFF8FAFC),
                    child: _buildMachineryImage(
                      path: variant.imageUrl,
                      width: 76,
                      height: 76,
                      fallbackIcon: _getVariantIcon(variant.categoryId),
                      iconColor: orangeAccent,
                      isDark: isDark,
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Middle: Title and Large Formatted Rates
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Item Title (e.g. 21 - 40 HP, Tractors)
                      Text(
                        variant.localizedLabel,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.bold,
                          color: titleColor,
                          letterSpacing: -0.2,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 6),

                      // Large prominent Daily Price
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '₹${NumberFormat('#,##,###').format(variant.pricePerDay.toInt())}',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
                                letterSpacing: -0.3,
                              ),
                            ),
                            Text(
                              TranslationService.translate('per_day_unit'),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Weekly & Monthly Breakdown
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '₹${NumberFormat('#,##,###').format(variant.pricePerWeek.toInt())}${TranslationService.translate('per_wk_unit')}  •  ₹${NumberFormat('#,##,###').format(variant.pricePerMonth.toInt())}${TranslationService.translate('per_mo_unit')}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // Right: Orange Pill "Book Now" Button
                ElevatedButton.icon(
                  onPressed: onBook ?? onAddToCart,
                  icon: const Icon(Icons.calendar_month, size: 13),
                  label: Text(
                    actionLabel == 'Book Now'
                        ? TranslationService.translate('book_now')
                        : actionLabel,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.1,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: orangeAccent,
                    foregroundColor: Colors.white,
                    elevation: 2,
                    shadowColor: orangeAccent.withValues(alpha: 0.35),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    shape: const StadiumBorder(),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
