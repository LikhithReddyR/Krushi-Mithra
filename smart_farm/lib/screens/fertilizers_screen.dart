import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/screens/cart_screen.dart';
import 'package:smart_farm/screens/product_detail_screen.dart';
import 'package:smart_farm/services/cart_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/screens/shop_screen.dart'; // to get Product model

class FertilizersScreen extends StatefulWidget {
  const FertilizersScreen({super.key});

  @override
  State<FertilizersScreen> createState() => _FertilizersScreenState();
}

class _FertilizersScreenState extends State<FertilizersScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;
  List<Product> _products = [];

  @override
  void initState() {
    super.initState();
    _fetchProducts();
  }

  Future<void> _fetchProducts() async {
    try {
      final snapshot = await _firestore.collection('fertilizers').get();
        if (snapshot.docs.isEmpty) {
          // Seed if empty
          await _seedDatabase();
          final newSnapshot = await _firestore.collection('fertilizers').get();
          if (mounted) {
            setState(() {
              _products = newSnapshot.docs.map((doc) => Product.fromMap(doc.data(), doc.id)).toList();
              _isLoading = false;
            });
          }
        } else {
          if (mounted) {
            setState(() {
              _products = snapshot.docs.map((doc) {
                var data = doc.data();
                String currentImg = data['image']?.toString() ?? '';
                if (currentImg.isEmpty || currentImg.contains('logo_round') || currentImg.endsWith('.png') || !currentImg.contains('/fertilizers/')) {
                  data['image'] = _resolveRealFertilizerImage(data['name'].toString(), currentImg);
                }
                return Product.fromMap(data, doc.id);
              }).toList();
              _isLoading = false;
            });
          }
      }
    } catch (e) {
      debugPrint("Error fetching fertilizers from Firebase: $e");
      if (mounted) {
        setState(() { _isLoading = false; });
      }
    }
  }

  static String _resolveRealFertilizerImage(String name, [String? currentImg]) {
    final n = name.toLowerCase();
    if (n.contains('urea')) return 'assets/images/fertilizers/urea_fertilizer.jpg';
    if (n.contains('dap') || n.contains('diammonium') || n.contains('phosphate')) return 'assets/images/fertilizers/dap_fertilizer.jpg';
    if (n.contains('npk') || n.contains('19-19-19') || n.contains('complex')) return 'assets/images/fertilizers/npk_fertilizer.jpg';
    if (n.contains('potash') || n.contains('mop') || n.contains('potassium')) return 'assets/images/fertilizers/potash_fertilizer.jpg';
    if (n.contains('zinc')) return 'assets/images/fertilizers/zinc_sulphate.jpg';
    if (n.contains('vermicompost') || n.contains('bio compost') || n.contains('vermicast')) return 'assets/images/fertilizers/bio_compost.jpg';
    if (n.contains('compost') || n.contains('manure')) return 'assets/images/fertilizers/organic_compost.jpg';
    if (n.contains('azospirillum')) return 'assets/images/fertilizers/azospirillum.jpg';
    if (n.contains('bone')) return 'assets/images/fertilizers/bone_meal.jpg';
    if (n.contains('epsom') || n.contains('magnesium')) return 'assets/images/fertilizers/epsom_salt.jpg';
    if (n.contains('trichoderma')) return 'assets/images/fertilizers/trichoderma.jpg';
    if (n.contains('saaf') || n.contains('fungicide')) return 'assets/images/fertilizers/saaf_fertilizer.jpg';
    return (currentImg != null && currentImg.isNotEmpty && !currentImg.contains('logo_round'))
        ? currentImg
        : 'assets/images/fertilizers/urea_fertilizer.jpg';
  }

  Future<void> _seedDatabase() async {
    List<Product> initialProducts = [
        Product(
          name: 'Urea Fertilizer (Prills 46% N)',
          category: 'Nitrogen Fertilizer',
          image: 'assets/images/fertilizers/urea_fertilizer.jpg',
          currentPrice: 266.0,
          originalPrice: 300.0,
          discountPercent: 11,
          likes: 540,
          quantity: '45 Kg',
          brand: 'IFFCO',
          description: 'High nitrogen prilled fertilizer for vigorous vegetative crop growth and tillering.',
          suitableCrops: 'Paddy, Wheat, Maize, Sugarcane',
        ),
        Product(
          name: 'DAP (Di-Ammonium Phosphate 18-46-0)',
          category: 'Phosphatic Fertilizer',
          image: 'assets/images/fertilizers/dap_fertilizer.jpg',
          currentPrice: 1350.0,
          originalPrice: 1500.0,
          discountPercent: 10,
          likes: 480,
          quantity: '50 Kg',
          brand: 'KRIBHCO',
          description: 'Essential basal fertilizer promoting deep root development and early plant vigor.',
          suitableCrops: 'All agricultural field crops',
        ),
        Product(
          name: 'NPK 19-19-19 Water Soluble Fertilizer',
          category: 'Complex Fertilizer',
          image: 'assets/images/fertilizers/npk_fertilizer.jpg',
          currentPrice: 180.0,
          originalPrice: 220.0,
          discountPercent: 18,
          likes: 360,
          quantity: '1 Kg',
          brand: 'Mahadhan',
          description: '100% water-soluble balanced NPK fertilizer for fertigation and foliar spray.',
          suitableCrops: 'Vegetables, Fruits, Flowers',
        ),
        Product(
          name: 'MOP Potash (Muriate of Potash 60% K2O)',
          category: 'Potassic Fertilizer',
          image: 'assets/images/fertilizers/potash_fertilizer.jpg',
          currentPrice: 1700.0,
          originalPrice: 1900.0,
          discountPercent: 10,
          likes: 290,
          quantity: '50 Kg',
          brand: 'IPL',
          description: 'Improves drought tolerance, grain filling, pest resistance, and fruit weight.',
          suitableCrops: 'Potato, Banana, Paddy, Cotton',
        ),
        Product(
          name: 'Kribhco Zinc Sulphate (21%)',
          category: 'Micronutrient',
          image: 'assets/images/fertilizers/zinc_sulphate.jpg',
          currentPrice: 410.0,
          originalPrice: 500.0,
          discountPercent: 18,
          likes: 230,
          quantity: '5 Kg',
          brand: 'KRIBHCO',
          description: 'Corrects Khaira disease in paddy and prevents yellowing in maize and wheat.',
          suitableCrops: 'Paddy, Maize, Citrus',
        ),
        Product(
          name: 'Enriched Bio Vermicompost',
          category: 'Organic Fertilizer',
          image: 'assets/images/fertilizers/bio_compost.jpg',
          currentPrice: 250.0,
          originalPrice: 320.0,
          discountPercent: 22,
          likes: 420,
          quantity: '10 Kg',
          brand: 'SKV Organics',
          description: 'Pure earthworm castings rich in beneficial microbes, humic acid, and soil carbon.',
          suitableCrops: 'All crops and kitchen gardens',
        ),
        Product(
          name: 'Decomposed Farmyard Compost',
          category: 'Organic Fertilizer',
          image: 'assets/images/fertilizers/organic_compost.jpg',
          currentPrice: 450.0,
          originalPrice: 550.0,
          discountPercent: 18,
          likes: 310,
          quantity: '25 Kg',
          brand: 'Krishi Vikas',
          description: 'Well-rotted organic manure restoring soil microbial life and water retention.',
          suitableCrops: 'Field crops & horticulture',
        ),
        Product(
          name: 'Azospirillum Bio-Fertilizer',
          category: 'Bio Fertilizer',
          image: 'assets/images/fertilizers/azospirillum.jpg',
          currentPrice: 180.0,
          originalPrice: 230.0,
          discountPercent: 21,
          likes: 188,
          quantity: '1 L',
          brand: 'BioAgri',
          description: 'Biological atmospheric nitrogen-fixing bacteria for non-leguminous crops.',
          suitableCrops: 'Paddy, Wheat, Maize, Millets',
        ),
        Product(
          name: 'Steamed Bone Meal Powder',
          category: 'Organic Fertilizer',
          image: 'assets/images/fertilizers/bone_meal.jpg',
          currentPrice: 320.0,
          originalPrice: 400.0,
          discountPercent: 20,
          likes: 175,
          quantity: '5 Kg',
          brand: 'OrganiBloom',
          description: 'Slow-release natural phosphorus and calcium for abundant flowering and fruiting.',
          suitableCrops: 'Fruit trees, Vegetables, Roses',
        ),
        Product(
          name: 'Agricultural Epsom Salt (Magnesium Sulphate)',
          category: 'Secondary Nutrient',
          image: 'assets/images/fertilizers/epsom_salt.jpg',
          currentPrice: 140.0,
          originalPrice: 180.0,
          discountPercent: 22,
          likes: 215,
          quantity: '1 Kg',
          brand: 'AgriPure',
          description: 'Cures interveinal chlorosis, enhances chlorophyll synthesis and deep green leaves.',
          suitableCrops: 'Chilli, Tomato, Capsicum',
        ),
        Product(
          name: 'Trichoderma Viride Bio-Fungicide',
          category: 'Biocontrol',
          image: 'assets/images/fertilizers/trichoderma.jpg',
          currentPrice: 280.0,
          originalPrice: 350.0,
          discountPercent: 20,
          likes: 290,
          quantity: '1 Kg',
          brand: 'AgriLife',
          description: 'Beneficial antagonistic fungus protecting root zones against Fusarium wilt and damping off.',
          suitableCrops: 'Pulses, Vegetables, Cotton',
        ),
        Product(
          name: 'Saaf Contact & Systemic Fungicide',
          category: 'Fungicide',
          image: 'assets/images/fertilizers/saaf_fertilizer.jpg',
          currentPrice: 120.0,
          originalPrice: 170.0,
          discountPercent: 29,
          likes: 245,
          quantity: '250 g',
          brand: 'UPL',
          description: 'Carbendazim 12% + Mancozeb 63% WP. Dual action leaf and seed protector.',
          suitableCrops: 'Groundnut, Paddy, Chilli',
        ),
    ];
    
    WriteBatch batch = _firestore.batch();
    for (var prod in initialProducts) {
      DocumentReference docRef = _firestore.collection('fertilizers').doc();
      batch.set(docRef, prod.toMap());
    }
    await batch.commit();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, lang, child) {
        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          appBar: _buildAppBar(),
          body: Column(
            children: [
              Expanded(
                child: _isLoading 
                    ? Center(child: CircularProgressIndicator(color: Theme.of(context).primaryColor))
                    : _buildProductGrid(),
              ),
            ],
          ),
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
      elevation: 0,
      leading: IconButton(
        icon: Icon(Icons.arrow_back, color: Theme.of(context).iconTheme.color),
        onPressed: () => Navigator.pop(context),
      ),
      title: Text(TranslationService.translate('fertilizers'), style: TextStyle(color: Theme.of(context).textTheme.titleLarge?.color, fontWeight: FontWeight.bold)),
      actions: [
        Stack(
          alignment: Alignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.shopping_cart_outlined, color: Theme.of(context).iconTheme.color?.withOpacity(0.6)),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const CartScreen()));
              },
            ),
            Positioned(
              right: 8,
              top: 8,
              child: ListenableBuilder(
                listenable: CartService.instance,
                builder: (context, child) {
                  final totalItems = CartService.instance.totalItems;
                  if (totalItems == 0) return const SizedBox.shrink();
                  
                  return Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(color: Theme.of(context).primaryColor, shape: BoxShape.circle),
                    child: Text('$totalItems', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  );
                },
              ),
            )
          ],
        ),
      ],
    );
  }

  Widget _buildProductGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65, 
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _products.length,
      itemBuilder: (context, index) {
        return _buildProductCard(_products[index]);
      },
    );
  }

  Widget _buildProductCard(Product product) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final themeContext = context;
    
    return GestureDetector(
      onTap: () {
        Navigator.push(themeContext, MaterialPageRoute(builder: (_) => ProductDetailScreen(product: product)));
      },
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(themeContext).cardColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: isDark ? Colors.white10 : Colors.grey.withOpacity(0.2)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.3 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),
                  Expanded(
                    child: Center(
                      child: product.image.startsWith('http')
                          ? Image.network(
                              product.image,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) => Icon(Icons.image_not_supported, size: 50, color: isDark ? Colors.white12 : Colors.black12),
                            )
                          : product.image.startsWith('base64:')
                              ? Image.memory(
                                  product.decodedImage ?? (() {
                                    final bytes = base64Decode(product.image.substring(7));
                                    product.setDecodedImage(bytes);
                                    return bytes;
                                  })(),
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                  errorBuilder: (context, error, stackTrace) => Icon(Icons.image_not_supported, size: 50, color: isDark ? Colors.white12 : Colors.black12),
                                )
                              : Image.asset(
                                  product.image,
                                  fit: BoxFit.contain,
                                  errorBuilder: (context, error, stackTrace) => Icon(Icons.image_not_supported, size: 50, color: isDark ? Colors.white12 : Colors.black12),
                                ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    TranslationService.translateProductName(product.name),
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Theme.of(themeContext).textTheme.bodyLarge?.color),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${TranslationService.translateBrand(product.brand)} • ${TranslationService.translateQuantity(product.quantity)}',
                    style: TextStyle(fontSize: 10, color: isDark ? Colors.white60 : Colors.black54),
                  ),
                  Text(
                    TranslationService.translateCategory(product.category),
                    style: TextStyle(fontSize: 10, color: isDark ? Theme.of(themeContext).primaryColor : Colors.green),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Text('₹${product.currentPrice.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Theme.of(themeContext).textTheme.bodyLarge?.color)),
                      const SizedBox(width: 4),
                      Text('₹${product.originalPrice.toInt()}', style: TextStyle(color: isDark ? Colors.white24 : Colors.grey, fontSize: 10, decoration: TextDecoration.lineThrough)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      InkWell(
                        onTap: () {
                          final transName = TranslationService.translateProductName(product.name);
                          final addedMsg = TranslationService.translate('added_to_cart');
                          CartService.instance.addToCart(product);
                          ScaffoldMessenger.of(themeContext).hideCurrentSnackBar();
                          ScaffoldMessenger.of(themeContext).showSnackBar(
                            SnackBar(
                              content: Text('$transName $addedMsg', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              backgroundColor: Theme.of(themeContext).primaryColor,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              duration: const Duration(seconds: 2),
                              action: SnackBarAction(
                                label: TranslationService.isKannada() ? 'ನೋಡಿ' : 'VIEW',
                                textColor: Colors.white,
                                onPressed: () {
                                  Navigator.push(themeContext, MaterialPageRoute(builder: (_) => CartScreen()));
                                },
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(color: Theme.of(themeContext).primaryColor, borderRadius: BorderRadius.circular(4)),
                          child: const Icon(Icons.add, size: 20, color: Colors.white),
                        ),
                      ),
                    ],
                  )
                ],
              ),
            ),
            Positioned(
              top: 12,
              left: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: const BoxDecoration(
                  color: Color(0xFFE91E63),
                  borderRadius: BorderRadius.only(topRight: Radius.circular(10), bottomRight: Radius.circular(10)),
                ),
                child: Text(
                  '${product.discountPercent}% ${TranslationService.translate('off_tag')}',
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
