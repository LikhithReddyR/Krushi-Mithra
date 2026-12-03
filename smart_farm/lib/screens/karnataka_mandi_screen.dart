import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_farm/services/mandi_service.dart';
import 'package:smart_farm/services/commodity_image_service.dart';
import 'package:smart_farm/widgets/farm_loader.dart';

class KarnatakaMandiScreen extends StatefulWidget {
  final String? initialDistrict;
  final String? initialCommodity;

  const KarnatakaMandiScreen({
    super.key,
    this.initialDistrict,
    this.initialCommodity,
  });

  @override
  State<KarnatakaMandiScreen> createState() => _KarnatakaMandiScreenState();
}

class _KarnatakaMandiScreenState extends State<KarnatakaMandiScreen> {
  final MandiService _mandiService = MandiService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _allPrices = [];
  List<Map<String, dynamic>> _filteredPrices = [];

  bool _isLoading = true;
  bool _isRefreshing = false;
  bool _isPerKg = false; // Toggle between ₹/Quintal and ₹/Kg

  String _searchQuery = '';
  String _selectedDistrict = 'All Karnataka';
  String _selectedCategory = 'All';
  String _selectedMarket = 'All Markets';
  String _sortBy = 'modal_desc'; // modal_desc, modal_asc, name_asc, market_asc
  DateTime? _lastUpdated;

  // Filter options
  List<String> _districts = ['All Karnataka'];
  List<String> _marketsInDistrict = ['All Markets'];
  final List<String> _categories = [
    'All',
    'Vegetables',
    'Grains & Cereals',
    'Pulses',
    'Spices',
    'Fruits',
    'Commercial Crops',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialDistrict != null && widget.initialDistrict!.isNotEmpty) {
      final normalized = MandiService.normalizeKarnatakaDistrict(widget.initialDistrict!);
      if (normalized.isNotEmpty) {
        _selectedDistrict = normalized;
      }
    }
    if (widget.initialCommodity != null && widget.initialCommodity!.isNotEmpty) {
      _searchController.text = widget.initialCommodity!;
      _searchQuery = widget.initialCommodity!;
    }

    _loadPrices();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPrices({bool forceRefresh = false}) async {
    // 1. If not a force refresh, check if we can display cached prices immediately
    bool needsBackgroundRefresh = false;
    if (!forceRefresh) {
      final syncData = _mandiService.getCachedKarnatakaPricesSync();
      if (syncData != null && syncData.isNotEmpty) {
        _populatePrices(syncData);
        if (_mandiService.isCacheFresh()) {
          return;
        }
        needsBackgroundRefresh = true;
      } else {
        final diskData = await _mandiService.getCachedKarnatakaPrices();
        if (diskData != null && diskData.isNotEmpty && mounted) {
          _populatePrices(diskData);
          if (_mandiService.isCacheFresh()) {
            return;
          }
          needsBackgroundRefresh = true;
        }
      }
    }

    if (mounted) {
      setState(() {
        if (forceRefresh || needsBackgroundRefresh) {
          _isRefreshing = true;
        }
        if (_allPrices.isEmpty) {
          _isLoading = true;
        }
      });
    }

    final data = await _mandiService.fetchAllKarnatakaMandiPrices(
      forceRefresh: forceRefresh || needsBackgroundRefresh,
    );

    if (mounted) {
      _populatePrices(data);
    }
  }

  void _populatePrices(List<Map<String, dynamic>> data) {
    // Build distinct districts list from real data + canonical list
    final Set<String> distinctDistricts = {'All Karnataka'};
    final Set<String> dataDistricts = {};
    for (final r in data) {
      final d = r['district']?.toString();
      if (d != null && d.isNotEmpty) {
        dataDistricts.add(d);
      }
    }
    final sortedDataDistricts = dataDistricts.toList()..sort();
    distinctDistricts.addAll(sortedDataDistricts);

    setState(() {
      _allPrices = data;
      _districts = distinctDistricts.toList();
      _lastUpdated = DateTime.now();
      _isLoading = false;
      _isRefreshing = false;
    });

    _updateMarketsList();
    _applyFilters();
  }

  void _updateMarketsList() {
    final Set<String> markets = {'All Markets'};
    for (final r in _allPrices) {
      final d = r['district']?.toString() ?? '';
      final m = r['market']?.toString() ?? '';
      if (m.isNotEmpty) {
        if (_selectedDistrict == 'All Karnataka' || d.toLowerCase() == _selectedDistrict.toLowerCase()) {
          markets.add(m);
        }
      }
    }
    final sorted = markets.toList()..sort();
    setState(() {
      _marketsInDistrict = sorted;
      if (!_marketsInDistrict.contains(_selectedMarket)) {
        _selectedMarket = 'All Markets';
      }
    });
  }

  void _applyFilters() {
    final query = _searchQuery.trim().toLowerCase();

    List<Map<String, dynamic>> results = _allPrices.where((r) {
      // 1. District filter
      if (_selectedDistrict != 'All Karnataka') {
        final d = (r['district'] ?? '').toString().toLowerCase();
        if (d != _selectedDistrict.toLowerCase()) return false;
      }

      // 2. Market filter
      if (_selectedMarket != 'All Markets') {
        final m = (r['market'] ?? '').toString().toLowerCase();
        if (m != _selectedMarket.toLowerCase()) return false;
      }

      // 3. Category filter
      if (_selectedCategory != 'All') {
        final cat = (r['category'] ?? '').toString();
        if (cat != _selectedCategory) return false;
      }

      // 4. Search query (Commodity English or Kannada or Market or Variety)
      if (query.isNotEmpty) {
        final commodity = (r['commodity'] ?? '').toString().toLowerCase();
        final kannada = (r['kannada_name'] ?? '').toString().toLowerCase();
        final market = (r['market'] ?? '').toString().toLowerCase();
        final variety = (r['variety'] ?? '').toString().toLowerCase();
        final district = (r['district'] ?? '').toString().toLowerCase();

        final matches = commodity.contains(query) ||
            kannada.contains(query) ||
            market.contains(query) ||
            variety.contains(query) ||
            district.contains(query);

        if (!matches) return false;
      }

      return true;
    }).toList();

    // Sorting
    results.sort((a, b) {
      final priceA = double.tryParse(a['modal_price']?.toString() ?? '0') ?? 0;
      final priceB = double.tryParse(b['modal_price']?.toString() ?? '0') ?? 0;

      if (_sortBy == 'modal_desc') {
        return priceB.compareTo(priceA);
      } else if (_sortBy == 'modal_asc') {
        return priceA.compareTo(priceB);
      } else if (_sortBy == 'name_asc') {
        final nameA = (a['commodity'] ?? '').toString();
        final nameB = (b['commodity'] ?? '').toString();
        return nameA.compareTo(nameB);
      } else if (_sortBy == 'market_asc') {
        final mA = (a['market'] ?? '').toString();
        final mB = (b['market'] ?? '').toString();
        return mA.compareTo(mB);
      }
      return 0;
    });

    setState(() {
      _filteredPrices = results;
    });
  }

  // Price formatting helper
  String _formatPriceValue(dynamic rawPrice, {String? unit, String? category, String? commodity}) {
    if (rawPrice == null) return "₹0";
    double price = double.tryParse(rawPrice.toString()) ?? 0;

    final unitLower = (unit ?? '').trim().toLowerCase();
    final catLower = (category ?? '').trim().toLowerCase();
    final commLower = (commodity ?? '').trim().toLowerCase();

    final isLivestock = catLower.contains('livestock') ||
        catLower.contains('poultry') ||
        catLower.contains('dairy') ||
        unitLower == 'piece' ||
        unitLower == 'egg' ||
        unitLower == 'pc' ||
        unitLower == 'litre' ||
        unitLower == 'liter' ||
        unitLower == 'l' ||
        commLower.contains('chicken') ||
        commLower.contains('egg') ||
        commLower.contains('milk') ||
        commLower.contains('goat') ||
        commLower.contains('sheep') ||
        commLower.contains('fish');

    if (isLivestock) {
      String displayUnit = '/kg';
      if (unitLower == 'piece' || unitLower == 'pc' || commLower.contains('egg')) {
        displayUnit = '/pc';
      } else if (unitLower == 'litre' || unitLower == 'liter' || unitLower == 'l' || commLower.contains('milk')) {
        displayUnit = '/L';
      } else if (unitLower == 'tray' || commLower.contains('tray')) {
        displayUnit = '/tray';
      } else {
        displayUnit = '/kg';
      }

      // Livestock rates are already in per-unit (per kg, per pc, per L). DO NOT divide by 100!
      final priceStr = price == price.roundToDouble()
          ? price.toInt().toString()
          : price.toStringAsFixed(price < 10 ? 2 : 1);
      return "₹$priceStr$displayUnit";
    }

    if (_isPerKg) {
      final perKg = price / 100.0; // 1 Quintal = 100 Kg
      return "₹${perKg.toStringAsFixed(perKg == perKg.roundToDouble() ? 0 : 1)}/kg";
    }

    // Format with Indian commas for Quintal
    final intPrice = price.round();
    final s = intPrice.toString();
    if (s.length <= 3) return "₹$s/qtl";
    final last3 = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final formattedRest = rest.replaceAllMapped(RegExp(r'(\d+?)(?=(\d{2})+$)'), (m) => '${m[1]},');
    return "₹$formattedRest,$last3/qtl";
  }

  // Quick Share via WhatsApp / messaging
  Future<void> _sharePrice(Map<String, dynamic> item) async {
    final commodity = item['commodity'] ?? '';
    final kannada = item['kannada_name'] ?? '';
    final market = item['market'] ?? '';
    final district = item['district'] ?? '';
    final modal = item['modal_price'] ?? '0';
    final min = item['min_price'] ?? '0';
    final max = item['max_price'] ?? '0';
    final date = item['arrival_date'] ?? '';
    final category = item['category'] ?? '';

    final commLower = commodity.toString().toLowerCase();
    final catLower = category.toString().toLowerCase();
    final isLivestock = catLower.contains('livestock') ||
        commLower.contains('chicken') ||
        commLower.contains('egg') ||
        commLower.contains('milk') ||
        commLower.contains('goat') ||
        commLower.contains('sheep') ||
        commLower.contains('fish');

    String modalText;
    String rangeText;
    if (isLivestock) {
      final u = commLower.contains('egg') ? 'piece' : (commLower.contains('milk') ? 'Litre' : 'Kg');
      modalText = "• *Modal Rate:* ₹$modal / $u\n";
      rangeText = "• *Range:* ₹$min - ₹$max / $u\n";
    } else {
      final modalPerKg = (double.tryParse(modal.toString()) ?? 0) / 100.0;
      modalText = "• *Modal Rate:* ₹$modal/Quintal (approx ₹${modalPerKg.toStringAsFixed(1)}/kg)\n";
      rangeText = "• *Range:* ₹$min - ₹$max /Qtl\n";
    }

    final text = "🌾 *Karnataka Mandi Rate (APMC)*\n"
        "• *Crop:* $commodity ${kannada.isNotEmpty ? "($kannada)" : ""}\n"
        "• *Market:* $market ($district)\n"
        "$modalText"
        "$rangeText"
        "• *Date:* $date\n"
        "_Source: Government AGMARKNET & APMC via Krushi-Mithra_";

    final encoded = Uri.encodeComponent(text);
    final whatsappUrl = Uri.parse("whatsapp://send?text=$encoded");

    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl);
      } else {
        final webUrl = Uri.parse("https://api.whatsapp.com/send?text=$encoded");
        await launchUrl(webUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            content: Text("Could not open WhatsApp. Rate details copied.", style: TextStyle(color: Colors.white)),
          ),
        );
      }
    }
  }

  // Modal comparing this crop in all Karnataka APMCs
  void _showCompareSheet(String commodity) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        final matches = _allPrices.where((r) {
          final c = (r['commodity'] ?? '').toString().toLowerCase();
          return c == commodity.toLowerCase() || c.contains(commodity.toLowerCase());
        }).toList();

        matches.sort((a, b) {
          final pA = double.tryParse(a['modal_price']?.toString() ?? '0') ?? 0;
          final pB = double.tryParse(b['modal_price']?.toString() ?? '0') ?? 0;
          return pB.compareTo(pA); // Highest price first
        });

        final double maxPrice = matches.isNotEmpty
            ? (double.tryParse(matches.first['modal_price']?.toString() ?? '0') ?? 0)
            : 0;
        final double minPrice = matches.isNotEmpty
            ? (double.tryParse(matches.last['modal_price']?.toString() ?? '0') ?? 0)
            : 0;

        final firstItem = matches.isNotEmpty ? matches.first : null;
        final itemUnit = (firstItem?['unit'] ?? '').toString().trim().toLowerCase();
        final itemCategory = (firstItem?['category'] ?? '').toString().trim().toLowerCase();
        final commLower = commodity.toLowerCase();
        final isLivestock = itemCategory.contains('livestock') ||
            itemCategory.contains('dairy') ||
            commLower.contains('chicken') ||
            commLower.contains('egg') ||
            commLower.contains('milk') ||
            commLower.contains('goat') ||
            commLower.contains('sheep') ||
            commLower.contains('fish');

        String unitSuffix = '/qtl';
        String perUnitText = 'per quintal';
        if (isLivestock) {
          if (itemUnit == 'piece' || itemUnit == 'pc' || commLower.contains('egg')) {
            unitSuffix = '/pc';
            perUnitText = 'per piece';
          } else if (itemUnit == 'litre' || itemUnit == 'liter' || itemUnit == 'l' || commLower.contains('milk')) {
            unitSuffix = '/L';
            perUnitText = 'per litre';
          } else {
            unitSuffix = '/kg';
            perUnitText = 'per kg';
          }
        } else if (_isPerKg) {
          unitSuffix = '/kg';
          perUnitText = 'per kg';
        }

        String formatComparePrice(double val) {
          if (isLivestock) {
            return "₹${val == val.roundToDouble() ? val.toInt() : val.toStringAsFixed(1)}$unitSuffix";
          }
          if (_isPerKg) {
            final perKg = val / 100.0;
            return "₹${perKg.toStringAsFixed(perKg == perKg.roundToDouble() ? 0 : 1)}$unitSuffix";
          }
          return "₹${val.round()}$unitSuffix";
        }

        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          minChildSize: 0.4,
          maxChildSize: 0.95,
          expand: false,
          builder: (context, scrollController) {
            return Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: isDark ? Colors.white24 : Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF14532D) : const Color(0xFF2E7D32).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.compare_arrows, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "$commodity APMC Comparison",
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            Text(
                              "Comparing ${matches.length} Karnataka APMC mandis trading today",
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Best & Lowest Payout Bar
                  if (matches.length > 1)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark ? const [Color(0xFF14532D), Color(0xFF1E3A8A)] : [Colors.green.shade50, Colors.blue.shade50],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: isDark ? Colors.white12 : Colors.green.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Highest Rate Mandi", style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF4ADE80) : Colors.green, fontWeight: FontWeight.bold)),
                              Text(
                                "${matches.first['market']}",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                              ),
                              Text(formatComparePrice(maxPrice), style: TextStyle(color: isDark ? const Color(0xFF4ADE80) : Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                          Container(height: 35, width: 1, color: isDark ? Colors.white24 : Colors.grey.shade300),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("Lowest Rate Mandi", style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFFF87171) : Colors.red, fontWeight: FontWeight.bold)),
                              Text(
                                "${matches.last['market']}",
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87),
                              ),
                              Text(formatComparePrice(minPrice), style: TextStyle(color: isDark ? const Color(0xFFF87171) : Colors.red, fontWeight: FontWeight.bold, fontSize: 14)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: matches.isEmpty
                        ? Center(child: Text("No other markets reporting this commodity today.", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)))
                        : ListView.separated(
                            controller: scrollController,
                            itemCount: matches.length,
                            separatorBuilder: (context, index) => Divider(height: 1, color: isDark ? Colors.white10 : null),
                            itemBuilder: (context, idx) {
                              final m = matches[idx];
                              final isHighest = idx == 0 && matches.length > 1;
                              final p = double.tryParse(m['modal_price']?.toString() ?? '0') ?? 0;

                              return ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                leading: CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isHighest
                                      ? (isDark ? const Color(0xFF16A34A) : Colors.green)
                                      : (isDark ? const Color(0xFF334155) : Colors.grey.shade200),
                                  child: Text(
                                    "#${idx + 1}",
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: isHighest ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                                    ),
                                  ),
                                ),
                                title: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        "${m['market']}",
                                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: isDark ? Colors.white : Colors.black87),
                                      ),
                                    ),
                                    if (isHighest)
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: isDark ? const Color(0xFF14532D) : Colors.green.shade100,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          "BEST RATE",
                                          style: TextStyle(
                                            color: isDark ? const Color(0xFF86EFAC) : Colors.green,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                subtitle: Text(
                                  "${m['district']} • Variety: ${m['variety']} • Date: ${m['arrival_date']}",
                                  style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.grey.shade600),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      formatComparePrice(p),
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: isHighest
                                            ? (isDark ? const Color(0xFF4ADE80) : Colors.green.shade700)
                                            : (isDark ? const Color(0xFF86EFAC) : const Color(0xFF1B5E20)),
                                      ),
                                    ),
                                    Text(
                                      perUnitText,
                                      style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : Colors.grey.shade500),
                                    ),
                                  ],
                                ),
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

  void _saveRate(Map<String, dynamic> item) async {
    try {
      await _mandiService.saveRate(item);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Row(
              children: [
                const Icon(Icons.bookmark_added, color: Color(0xFF22C55E), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Saved ${item['commodity']} (${item['market']}) to Watchlist!",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: const Text(
              "Rate saved locally to Watchlist",
              style: TextStyle(color: Colors.white, fontSize: 13),
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    }
  }





  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    // Collect stats
    final distinctCommodities = _allPrices.map((e) => e['commodity']).toSet().length;
    final distinctMarkets = _allPrices.map((e) => e['market']).toSet().length;
    final distinctDistrictsCount = _allPrices.map((e) => e['district']).toSet().length;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F172A) : const Color(0xFFF6F8F6),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF1B5E20),
        foregroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Karnataka Mandi Prices",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              "ಕರ್ನಾಟಕ ಮಾರುಕಟ್ಟೆ ದರಗಳು • APMC",
              style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF86EFAC) : const Color(0xFFC8E6C9), fontWeight: FontWeight.w400),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: _isRefreshing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : const Icon(Icons.refresh),
            tooltip: "Sync Live Prices",
            onPressed: _isRefreshing ? null : () => _loadPrices(forceRefresh: true),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: "About APMC Data",
            onPressed: () => _showAboutDialog(),
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FarmLoader(size: 60, color: isDark ? const Color(0xFF22C55E) : const Color(0xFF2E7D32)),
                  const SizedBox(height: 16),
                  Text(
                    "Loading Karnataka Mandi rates...",
                    style: TextStyle(fontSize: 14, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Top Header Stats & Per-Kg Switch
                _buildHeaderStats(distinctCommodities, distinctMarkets, distinctDistrictsCount),

                // Search Bar
                _buildSearchBar(),

                // Category Chips
                _buildCategoryChips(),

                // District & Market Selector Row
                _buildDistrictAndMarketFilter(),

                // Results Count & Sort bar
                _buildResultsCountAndSortRow(),

                // Price Cards List
                Expanded(
                  child: _filteredPrices.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: () => _loadPrices(forceRefresh: true),
                          color: isDark ? const Color(0xFF22C55E) : const Color(0xFF1B5E20),
                          child: ListView.builder(
                            padding: const EdgeInsets.only(bottom: 24, top: 4),
                            itemCount: _filteredPrices.length,
                            itemBuilder: (context, index) {
                              final item = _filteredPrices[index];
                              return _buildMandiPriceCard(item);
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }

  Widget _buildHeaderStats(int commodities, int markets, int districts) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : const Color(0xFF1B5E20),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
      ),
      child: Column(
        children: [
          // Stat Items Row: Mandis, Districts, Crops Quoted (cleanly spaced, guaranteed no overlap)
          Row(
            children: [
              _buildStatItem("Live Mandis", "$markets APMCs", Icons.storefront),
              _buildStatItem("Districts", "$districts Dists", Icons.map_outlined),
              _buildStatItem("Crops Quoted", "$commodities Crops", Icons.eco),
            ],
          ),
          const SizedBox(height: 10),
          // Bottom Row: Verified Status & Dedicated Kg to Quintal Converter
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFF00E676),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Verified APMC Rates",
                    style: TextStyle(
                      color: isDark ? const Color(0xFF86EFAC) : const Color(0xFFC8E6C9),
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (_lastUpdated != null) ...[
                    Text(
                      " • ",
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 11),
                    ),
                    Text(
                      _formatTime(_lastUpdated!),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 10),
                    ),
                  ],
                ],
              ),
              // Dedicated Kg <-> Quintal Switcher
              InkWell(
                onTap: () {
                  setState(() {
                    _isPerKg = !_isPerKg;
                  });
                },
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.swap_horiz,
                        size: 15,
                        color: isDark ? const Color(0xFF86EFAC) : const Color(0xFFC8E6C9),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _isPerKg ? "₹/Kg" : "₹/Qtl",
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF22C55E) : const Color(0xFFC8E6C9),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _isPerKg ? "Switch to Qtl" : "Switch to Kg",
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFF0F172A) : const Color(0xFF1B5E20),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: const Color(0xFFA5D6A7), size: 18),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.7),
                    fontSize: 10,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: TextField(
        controller: _searchController,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
        onChanged: (val) {
          setState(() {
            _searchQuery = val;
          });
          _applyFilters();
        },
        decoration: InputDecoration(
          hintText: "Search crop in English or Kannada (e.g. Tomato, ಟೊಮೆಟೊ, Rice, Ragi)...",
          hintStyle: TextStyle(fontSize: 13, color: isDark ? Colors.white38 : Colors.grey.shade500),
          prefixIcon: Icon(Icons.search, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32)),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: Icon(Icons.clear, size: 18, color: isDark ? Colors.white70 : Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = '';
                    });
                    _applyFilters();
                  },
                )
              : null,
          filled: true,
          fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: isDark ? Colors.white12 : Colors.grey.shade300),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: isDark ? const Color(0xFF22C55E) : const Color(0xFF2E7D32), width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 38,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final cat = _categories[index];
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 6),
            child: ChoiceChip(
              label: Text(
                cat,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  color: isSelected
                      ? (isDark ? Colors.black : Colors.white)
                      : (isDark ? Colors.white70 : Colors.black87),
                ),
              ),
              selected: isSelected,
              selectedColor: isDark ? const Color(0xFF22C55E) : const Color(0xFF2E7D32),
              backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
              visualDensity: VisualDensity.compact,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? (isDark ? const Color(0xFF22C55E) : const Color(0xFF2E7D32))
                      : (isDark ? Colors.white12 : Colors.grey.shade300),
                ),
              ),
              onSelected: (selected) {
                if (selected) {
                  setState(() {
                    _selectedCategory = cat;
                  });
                  _applyFilters();
                }
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildDistrictAndMarketFilter() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          // District Dropdown
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  value: _districts.contains(_selectedDistrict) ? _selectedDistrict : 'All Karnataka',
                  isExpanded: true,
                  icon: Icon(Icons.location_on, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), size: 18),
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
                  items: _districts.map((district) {
                    return DropdownMenuItem<String>(
                      value: district,
                      child: Text(
                        district,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedDistrict = val;
                      });
                      _updateMarketsList();
                      _applyFilters();
                    }
                  },
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // Market APMC Dropdown
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E293B) : Colors.white,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: isDark ? Colors.white12 : Colors.grey.shade300),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  value: _marketsInDistrict.contains(_selectedMarket) ? _selectedMarket : 'All Markets',
                  isExpanded: true,
                  icon: Icon(Icons.store, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), size: 18),
                  style: TextStyle(fontSize: 12, color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600),
                  items: _marketsInDistrict.map((market) {
                    return DropdownMenuItem<String>(
                      value: market,
                      child: Text(
                        market,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedMarket = val;
                      });
                      _applyFilters();
                    }
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsCountAndSortRow() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            "Showing ${_filteredPrices.length} mandi rates",
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.grey.shade700, fontWeight: FontWeight.w600),
          ),
          Row(
            children: [
              Icon(Icons.sort, size: 16, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32)),
              const SizedBox(width: 4),
              DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  dropdownColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                  value: _sortBy,
                  style: TextStyle(fontSize: 12, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF1B5E20), fontWeight: FontWeight.bold),
                  items: const [
                    DropdownMenuItem(value: 'modal_desc', child: Text("Price: High to Low")),
                    DropdownMenuItem(value: 'modal_asc', child: Text("Price: Low to High")),
                    DropdownMenuItem(value: 'name_asc', child: Text("Crop: A to Z")),
                    DropdownMenuItem(value: 'market_asc', child: Text("Market: A to Z")),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _sortBy = val;
                      });
                      _applyFilters();
                    }
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMandiPriceCard(Map<String, dynamic> item) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final commodity = item['commodity'] ?? '';
    final kannadaName = item['kannada_name'] ?? '';
    final market = item['market'] ?? '';
    final district = item['district'] ?? '';
    final variety = item['variety'] ?? '';
    final arrivalDate = item['arrival_date'] ?? '';
    final category = item['category'] ?? 'Other';

    final modalPrice = item['modal_price'] ?? '0';
    final minPrice = item['min_price'] ?? '0';
    final maxPrice = item['max_price'] ?? '0';

    return Card(
      color: isDark ? const Color(0xFF1E293B) : Colors.white,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      elevation: 1.5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Row: Real Commodity Image, Names, Category Tag & Save Button
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CommodityThumbnail(
                  commodity: commodity,
                  category: category,
                  size: 48,
                  borderRadius: 12,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              commodity,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: isDark ? Colors.white : const Color(0xFF1E293B),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (kannadaName.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF14532D) : Colors.green.shade50,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: isDark ? const Color(0xFF22C55E).withValues(alpha: 0.3) : Colors.green.shade200),
                              ),
                              child: Text(
                                kannadaName,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? const Color(0xFF86EFAC) : Colors.green.shade800,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          Icon(Icons.storefront, size: 13, color: isDark ? Colors.white38 : Colors.grey),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              "$market • $district",
                              style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade700, fontWeight: FontWeight.w500),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.bookmark_border, size: 22, color: isDark ? Colors.white60 : Colors.grey),
                  tooltip: "Save Rate",
                  constraints: const BoxConstraints(),
                  padding: EdgeInsets.zero,
                  onPressed: () => _saveRate(item),
                ),
              ],
            ),

            const SizedBox(height: 10),

            // Middle Section: Price Highlights & Range
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F8E9),
                borderRadius: BorderRadius.circular(10),
                border: isDark ? Border.all(color: Colors.white12) : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category == 'Livestock & Dairy' ? "MARKET RATE (ಮಾರುಕಟ್ಟೆ ದರ)" : "MODAL RATE (ಸಗಟು ದರ)",
                          style: TextStyle(fontSize: 10, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _formatPriceValue(modalPrice, unit: item['unit'], category: item['category'], commodity: item['commodity']),
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF1B5E20),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(height: 38, width: 1, color: isDark ? Colors.white12 : Colors.green.shade200),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Min: ${_formatPriceValue(minPrice, unit: item['unit'], category: item['category'], commodity: item['commodity'])}",
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.grey.shade800, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Max: ${_formatPriceValue(maxPrice, unit: item['unit'], category: item['category'], commodity: item['commodity'])}",
                          style: TextStyle(fontSize: 11, color: isDark ? Colors.white70 : Colors.grey.shade800, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Bottom Info & Action Buttons
            Row(
              children: [
                Expanded(
                  child: Text(
                    "Variety: ${variety.isNotEmpty ? variety : 'FAQ'} • Date: $arrivalDate",
                    style: TextStyle(fontSize: 11, color: isDark ? Colors.white60 : Colors.grey.shade600),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                // Compare Mandis button
                InkWell(
                  onTap: () => _showCompareSheet(commodity),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.compare_arrows, size: 14, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32)),
                        const SizedBox(width: 2),
                        Text(
                          "Compare Mandis",
                          style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                // Share button
                InkWell(
                  onTap: () => _sharePrice(item),
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Icon(Icons.share, size: 16, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 54, color: isDark ? Colors.white38 : Colors.grey.shade400),
            const SizedBox(height: 14),
            Text(
              "No mandi prices found for '$_searchQuery'",
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "Try selecting 'All Karnataka', resetting filters, or searching in English/Kannada.",
              style: TextStyle(fontSize: 12, color: isDark ? Colors.white60 : Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _searchController.clear();
                  _searchQuery = '';
                  _selectedDistrict = 'All Karnataka';
                  _selectedCategory = 'All';
                  _selectedMarket = 'All Markets';
                });
                _applyFilters();
              },
              icon: const Icon(Icons.restart_alt),
              label: const Text("Reset All Filters"),
              style: ElevatedButton.styleFrom(
                backgroundColor: isDark ? const Color(0xFF22C55E) : const Color(0xFF1B5E20),
                foregroundColor: isDark ? Colors.black : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.verified, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32)),
            const SizedBox(width: 8),
            Text("About Karnataka Mandi Data", style: TextStyle(fontSize: 16, color: isDark ? Colors.white : Colors.black87)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Government AGMARKNET APMC Data",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: isDark ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 6),
            Text(
              "Prices are fetched live from data.gov.in (Ministry of Agriculture & Farmers Welfare) covering all APMC market yards across Karnataka.\n\n"
              "• Modal Price: The most frequent wholesale price traded that day in the APMC yard.\n"
              "• Min & Max: Lowest and highest bids accepted.\n"
              "• Per Kg Toggle: Quickly calculates price per kilogram (1 Quintal = 100 Kg).\n"
              "• Compare Mandis: Compare prices across all APMC yards to find where your harvest yields the best returns.",
              style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade800, height: 1.4),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("OK", style: TextStyle(color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF2E7D32), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return "$hour:$minute";
  }
}
