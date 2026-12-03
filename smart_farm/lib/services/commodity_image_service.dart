import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:smart_farm/services/cdn_image_service.dart';

/// Service providing real web-sourced photographs for all Mandi commodities
/// (Fruits, Vegetables, Grains, Pulses, Spices, Commercial Crops, and Livestock).
/// Automatically connects to ImageKit CDN through Firebase Firestore with local fallback.
class CommodityImageService {
  static const String _baseDir = 'assets/images/crops';

  /// Standard normalized crop key
  static String getCropKey(String commodity, [String? category]) {
    final lower = commodity.toLowerCase().trim();
    final catLower = (category ?? '').toLowerCase().trim();

    // 1. Spices & Commercial (Match Turmeric FIRST so 'tur' never matches turmeric!)
    if (lower.contains('turmeric') || lower.contains('haldi') || lower.contains('arishina')) return 'turmeric';
    if (lower.contains('arecanut') || lower.contains('supari') || lower.contains('betelnut') || lower.contains('adike')) return 'arecanut';
    if (lower.contains('coconut') || lower.contains('copra') || lower.contains('tenginakayi') || lower.contains('nariyal')) return 'coconut';
    if (lower.contains('cotton') || lower.contains('kapas') || lower.contains('hatti')) return 'cotton';
    if (lower.contains('coffee') || lower.contains('kaapi')) return 'coffee';
    if (lower.contains('groundnut') || lower.contains('peanut') || lower.contains('shenga') || lower.contains('kadalekayi')) return 'groundnut';
    if (lower.contains('sunflower') || lower.contains('suryakanthi')) return 'sunflower';
    if (lower.contains('dry chilli') || lower.contains('byadgi') || lower.contains('red chilli') || lower.contains('ona menasina')) return 'byadgi_chilli';
    if (lower.contains('pepper') || lower.contains('menasu') || lower.contains('kali mirch')) return 'black_pepper';
    if (lower.contains('cardamom') || lower.contains('yalakkai') || lower.contains('elaichi')) return 'cardamom';
    if (lower.contains('sugarcane') || lower.contains('kabbu') || lower.contains('ganna')) return 'sugarcane';
    if (lower.contains('cashew') || lower.contains('kaju') || lower.contains('geru')) return 'cashew';
    if (lower.contains('tamarind') || lower.contains('hunase') || lower.contains('imli')) return 'tamarind';
    if (lower.contains('sesame') || lower.contains('ellu') || lower.contains('til')) return 'sesame';
    if (lower.contains('mustard') || lower.contains('sasive') || lower.contains('sarson')) return 'mustard';
    if (lower.contains('jaggery') || lower.contains('bella') || lower.contains('gur')) return 'jaggery';

    // 2. Pulses & Legumes (Specific first! Soyabean & Black gram must match before generic 'bean')
    if (lower.contains('bengal gram') || lower.contains('chana') || lower.contains('kadale') || lower.contains('chickpea')) return 'bengal_gram';
    if (lower.contains('red gram') || lower.contains('tur') || lower.contains('toor') || lower.contains('arhar') || lower.contains('togari') || lower.contains('pigeon pea')) return 'red_gram';
    if (lower.contains('green gram') || lower.contains('moong') || lower.contains('mung') || lower.contains('hesaru')) return 'green_gram';
    if (lower.contains('black gram') || lower.contains('urd') || lower.contains('urad') || lower.contains('uddu')) return 'black_gram';
    if (lower.contains('soyabean') || lower.contains('soybean') || lower.contains('soya')) return 'soyabean';
    if (lower.contains('green peas') || lower.contains('batani') || (lower.contains('peas') && !lower.contains('pigeon'))) return 'green_peas';
    if (lower.contains('beans') || lower.contains('french bean') || lower.contains('green bean')) return 'beans';
    if (lower.contains('gram') || lower.contains('dal') || lower.contains('dhal') || lower.contains('pulse') || lower.contains('lentil')) return 'pulses';

    // 3. Vegetables
    if (lower.contains('tomato')) return 'tomato';
    if (lower.contains('onion')) return 'onion';
    if (lower.contains('potato') && !lower.contains('sweet')) return 'potato';
    if (lower.contains('green chilli') || lower.contains('green chili') || lower.contains('chilli(green)')) return 'green_chilli';
    if (lower.contains('cabbage')) return 'cabbage';
    if (lower.contains('cauliflower')) return 'cauliflower';
    if (lower.contains('carrot')) return 'carrot';
    if (lower.contains('brinjal') || lower.contains('eggplant') || lower.contains('aubergine') || lower.contains('badanekayi')) return 'brinjal';
    if (lower.contains('garlic') || lower.contains('bellulli')) return 'garlic';
    if (lower.contains('ginger') || lower.contains('shunti')) return 'ginger';
    if (lower.contains('capsicum') || lower.contains('bell pepper')) return 'capsicum';
    if (lower.contains('cucumber') || lower.contains('southekayi')) return 'cucumber';
    if (lower.contains('bhindi') || lower.contains('okra') || lower.contains('ladies finger') || lower.contains('lady finger') || lower.contains('bhende')) return 'bhindi';
    if (lower.contains('drumstick') || lower.contains('nuggekayi') || lower.contains('moringa')) return 'drumstick';
    if (lower.contains('bitter gourd') || lower.contains('karela') || lower.contains('hagalakayi')) return 'bitter_gourd';
    if (lower.contains('bottle gourd') || lower.contains('lauki') || lower.contains('sorekayi')) return 'bottle_gourd';
    if (lower.contains('ridge gourd') || lower.contains('turai') || lower.contains('heerekoyi')) return 'ridge_gourd';
    if (lower.contains('radish') || lower.contains('mooli') || lower.contains('moolangi')) return 'radish';
    if (lower.contains('beetroot')) return 'beetroot';
    if (lower.contains('coriander') || lower.contains('dhania') || lower.contains('kothambari') || lower.contains('cilantro')) return 'coriander';
    if (lower.contains('spinach') || lower.contains('palak')) return 'spinach';
    if (lower.contains('mint') || lower.contains('pudina')) return 'mint';

    // 4. Fruits
    if (lower.contains('banana') || lower.contains('kela') || lower.contains('balehannu') || lower.contains('plantain')) return 'banana';
    if (lower.contains('mango') || lower.contains('mavinahannu') || lower.contains('aam')) return 'mango';
    if (lower.contains('pomegranate') || lower.contains('dalimbe') || lower.contains('anar')) return 'pomegranate';
    if (lower.contains('papaya') || lower.contains('parangi')) return 'papaya';
    if (lower.contains('grape') || lower.contains('drakshi')) return 'grapes';
    if (lower.contains('watermelon') || lower.contains('kallangadi')) return 'watermelon';
    if (lower.contains('muskmelon') || lower.contains('cantaloupe') || lower.contains('kharbooja')) return 'muskmelon';
    if (lower.contains('orange') || lower.contains('mosambi') || lower.contains('kithale')) return 'orange';
    if (lower.contains('apple') || lower.contains('sebu')) return 'apple';
    if (lower.contains('lemon') || lower.contains('lime') || lower.contains('nimbe')) return 'lemon';
    if (lower.contains('guava') || lower.contains('seebe') || lower.contains('amrood')) return 'guava';
    if (lower.contains('sapota') || lower.contains('chikoo') || lower.contains('chiku')) return 'sapota';
    if (lower.contains('pineapple') || lower.contains('ananas')) return 'pineapple';
    if (lower.contains('jackfruit') || lower.contains('halasu')) return 'jackfruit';

    // 5. Grains & Cereals
    if (lower.contains('ragi') || lower.contains('finger millet')) return 'ragi';
    if (lower.contains('paddy') || lower.contains('rice') || lower.contains('dhan') || lower.contains('bhatta')) return 'paddy';
    if (lower.contains('wheat') || lower.contains('godhi') || lower.contains('gehun')) return 'wheat';
    if (lower.contains('maize') || lower.contains('corn') || lower.contains('musukina jola') || lower.contains('makka')) return 'maize';
    if (lower.contains('jowar') || lower.contains('sorghum') || lower.contains('jola')) return 'jowar';
    if (lower.contains('bajra') || lower.contains('pearl millet') || lower.contains('sajje') || lower.contains('cumbu')) return 'bajra';

    // 6. Flowers
    if (lower.contains('marigold') || lower.contains('chendu hoovu') || lower.contains('genda')) return 'marigold';
    if (lower.contains('jasmine') || lower.contains('mallige') || lower.contains('malli')) return 'jasmine';
    if (lower.contains('rose') || lower.contains('gulabi')) return 'rose';

    // 7. Livestock & Dairy
    if (lower.contains('milk') || lower.contains('doodh') || lower.contains('halu')) return 'cow_milk';
    if (lower.contains('egg') || lower.contains('motte') || lower.contains('anda')) return 'egg';
    if (lower.contains('chicken') || lower.contains('broiler') || lower.contains('koli') || lower.contains('poultry')) return 'chicken';
    if (lower.contains('goat') || lower.contains('mutton') || lower.contains('chevon') || lower.contains('aadu')) return 'goat';
    if (lower.contains('sheep') || lower.contains('kuri') || lower.contains('bhed')) return 'sheep';
    if (lower.contains('fish') || lower.contains('meen') || lower.contains('machli')) return 'fish';

    // 8. Smart Category Fallbacks
    if (catLower.contains('vegetable')) return 'vegetables_fallback';
    if (catLower.contains('fruit')) return 'fruits_fallback';
    if (catLower.contains('grain') || catLower.contains('cereal')) return 'grains_fallback';
    if (catLower.contains('pulse')) return 'pulses';
    if (catLower.contains('spice')) return 'spices_fallback';

    return 'agriculture_fallback';
  }

  /// Map common commodity keywords to real photo assets
  static String getImagePath(String commodity, [String? category]) {
    final key = getCropKey(commodity, category);
    return '$_baseDir/$key.jpg';
  }
}

/// A thumbnail widget rendering real crop photography with rounded borders
/// Supports ImageKit CDN network image with fallback to bundled assets
class CommodityThumbnail extends StatelessWidget {
  final String commodity;
  final String category;
  final double size;
  final double borderRadius;

  const CommodityThumbnail({
    super.key,
    required this.commodity,
    required this.category,
    this.size = 48,
    this.borderRadius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final cropKey = CommodityImageService.getCropKey(commodity, category);
    final imagePath = CommodityImageService.getImagePath(commodity, category);
    final cdnUrl = CdnImageService.instance.getCropUrl(cropKey, width: (size * 2).toInt());

    Widget imageWidget;
    if (cdnUrl != null && cdnUrl.isNotEmpty) {
      imageWidget = CachedNetworkImage(
        imageUrl: cdnUrl,
        fit: BoxFit.cover,
        memCacheWidth: (size * 2).toInt(),
        memCacheHeight: (size * 2).toInt(),
        fadeInDuration: const Duration(milliseconds: 200),
        placeholder: (context, url) => Container(
          color: const Color(0xFFF1F5F9),
          child: const Center(
            child: SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 1.5, color: Color(0xFF16A34A)),
            ),
          ),
        ),
        errorWidget: (context, url, error) => Image.asset(
          imagePath,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            color: const Color(0xFFE2E8F0),
            child: const Icon(Icons.grass, color: Color(0xFF16A34A), size: 24),
          ),
        ),
      );
    } else {
      imageWidget = Image.asset(
        imagePath,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => Container(
          color: const Color(0xFFE2E8F0),
          child: const Icon(Icons.grass, color: Color(0xFF16A34A), size: 24),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Container(
        width: size,
        height: size,
        color: const Color(0xFFF1F5F9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            imageWidget,
            // Subtle dark vignette at bottom for contrast
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.15),
                  ],
                  stops: const [0.7, 1.0],
                ),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.08),
                  width: 0.5,
                ),
                borderRadius: BorderRadius.circular(borderRadius),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
