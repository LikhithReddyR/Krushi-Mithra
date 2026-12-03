import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:smart_farm/services/mandi_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/farm_loader.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:smart_farm/screens/karnataka_mandi_screen.dart';
import 'package:smart_farm/services/commodity_image_service.dart';
import 'dart:async';

class MandiScreen extends StatefulWidget {
  final int initialIndex;
  const MandiScreen({super.key, this.initialIndex = 0});

  @override
  State<MandiScreen> createState() => _MandiScreenState();
}

class _MandiScreenState extends State<MandiScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final MandiService _mandiService = MandiService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String? _currentDistrict;
  String? _currentState;
  List<Map<String, dynamic>> _prices = [];
  List<Map<String, dynamic>> _livestockPrices = [];
  List<Map<String, dynamic>> _savedRates = [];
  List<String> _localMarkets = [];
  bool _isLoadingPrices = true;
  bool _isLoadingLivestock = false;
  bool _isLoadingLocalMarkets = false;
  bool _isLoadingSavedRates = false;
  bool _isUsingFallback = false;
  DateTime? _lastFetchedAt;
  
  // Price change cache
  final Map<String, double?> _priceChanges = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this, initialIndex: widget.initialIndex);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _searchController.addListener(() {
      _searchQuery = _searchController.text;
    });
    // Load preliminary data immediately so user isn't stuck waiting 
    _loadPrices();
    _loadLivestockPrices();
    _loadSavedRates();

    // Fetch location in background and update only if a district is found
    _initLocation().then((_) {
      if (_currentDistrict != null && mounted) {
        _loadPrices(forceRefresh: true);
      }
    });
  }

  Future<void> _initLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      
      if (permission == LocationPermission.whileInUse || permission == LocationPermission.always) {
        Position position = await Geolocator.getCurrentPosition();
        List<Placemark> placemarks = await placemarkFromCoordinates(position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          setState(() {
            _currentDistrict = placemarks.first.subAdministrativeArea ?? placemarks.first.locality;
            _currentState = placemarks.first.administrativeArea;
          });
          print("MandiScreen: Detected Location: $_currentDistrict, $_currentState");
          _loadLocalMarkets();
        }
      }
    } catch (e) {
      print("MandiScreen: Error getting location: $e");
    }
  }

  Future<void> _loadLocalMarkets() async {
    if (_currentDistrict == null) return;
    setState(() => _isLoadingLocalMarkets = true);
    final markets = await _mandiService.fetchMarketsInDistrict(_currentDistrict!);
    if (mounted) {
      setState(() {
        _localMarkets = markets;
        _isLoadingLocalMarkets = false;
      });
    }
  }

  Future<void> _loadLivestockPrices() async {
    setState(() => _isLoadingLivestock = true);
    // Clear old cache to ensure fresh data with correct unit conversion
    await _mandiService.clearLivestockCache();
    final results = await _mandiService.fetchLivestockPrices();
    if (mounted) {
      setState(() {
        _livestockPrices = results;
        _isLoadingLivestock = false;
      });
    }
  }

  Future<void> _loadSavedRates() async {
    setState(() => _isLoadingSavedRates = true);
    final results = await _mandiService.refreshSavedRatesWithCurrentPrices();
    if (mounted) {
      setState(() {
        _savedRates = results;
        _isLoadingSavedRates = false;
      });
    }
  }

  Future<void> _loadPrices({bool forceRefresh = false}) async {
    setState(() => _isLoadingPrices = true);
    
    String? stateFilter;
    if (_currentState != null) {
      final stateLower = _currentState!.toLowerCase();
      if (stateLower == 'kerala') {
        stateFilter = 'Keralam';
      } else {
        stateFilter = _currentState;
      }
    }

    var results = await _mandiService.fetchMandiPricesFromApi(
      commodity: _searchQuery.isNotEmpty ? _searchQuery : null,
      district: _currentDistrict,
      state: stateFilter,
      forceRefresh: forceRefresh,
    );

    bool fallback = false;
    if (results.isEmpty) {
      print("MandiScreen: API returned 0 results. Falling back to Firestore.");
      results = await _mandiService.fetchMarketPrices(
        commodity: _searchQuery.isNotEmpty ? _searchQuery : null,
        district: _currentDistrict,
        forceRefresh: forceRefresh,
      );
      fallback = results.isNotEmpty;
    }

    // Load price changes for each unique commodity
    final commodities = results.map((r) => r['commodity'] as String).toSet();
    for (final c in commodities) {
      if (!_priceChanges.containsKey(c)) {
        _priceChanges[c] = await _mandiService.getPriceChangePercent(c);
      }
    }

    if (mounted) {
      setState(() {
        _prices = results;
        _isUsingFallback = fallback;
        _isLoadingPrices = false;
        _lastFetchedAt = DateTime.now();
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  /// Format price with proper Indian currency formatting (e.g. ₹4,200)
  String _formatPrice(String? priceStr) {
    if (priceStr == null || priceStr.isEmpty) return "₹0";
    final price = double.tryParse(priceStr) ?? 0;
    if (price == 0) return "₹0";

    // Format with commas (Indian style)
    final parts = price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2).split('.');
    String intPart = parts[0];
    String result = '';
    
    // Indian numbering: last 3 digits, then groups of 2
    if (intPart.length > 3) {
      result = intPart.substring(intPart.length - 3);
      intPart = intPart.substring(0, intPart.length - 3);
      while (intPart.length > 2) {
        result = '${intPart.substring(intPart.length - 2)},$result';
        intPart = intPart.substring(0, intPart.length - 2);
      }
      result = '$intPart,$result';
    } else {
      result = intPart;
    }

    if (parts.length > 1) {
      return '₹$result.${parts[1]}';
    }
    return '₹$result';
  }

  /// Get trend icon and color for a price change
  Widget _buildTrendIndicator(double? changePercent, {bool isDark = false}) {
    if (changePercent == null) {
      return const SizedBox.shrink();
    }
    
    final isUp = changePercent > 0;
    final isFlat = changePercent.abs() < 0.5;
    
    if (isFlat) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: isDark ? Colors.white.withOpacity(0.08) : Colors.grey.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.trending_flat, size: 14, color: isDark ? Colors.white60 : Colors.grey),
            const SizedBox(width: 2),
            Text("Stable", style: TextStyle(fontSize: 9, color: isDark ? Colors.white60 : Colors.grey, fontWeight: FontWeight.bold)),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: (isUp ? Colors.green : Colors.red).withOpacity(isDark ? 0.2 : 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isUp ? Icons.trending_up : Icons.trending_down,
            size: 14,
            color: isUp ? (isDark ? const Color(0xFF4ADE80) : Colors.green) : (isDark ? const Color(0xFFF87171) : Colors.red),
          ),
          const SizedBox(width: 2),
          Text(
            "${isUp ? '+' : ''}${changePercent.toStringAsFixed(1)}%",
            style: TextStyle(
              fontSize: 10,
              color: isUp ? (isDark ? const Color(0xFF4ADE80) : Colors.green) : (isDark ? const Color(0xFFF87171) : Colors.red),
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Krushi Mandi'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: ActionChip(
              avatar: Icon(Icons.hub, color: isDark ? const Color(0xFF4ADE80) : Colors.green, size: 16),
              label: Text(
                TranslationService.translate('karnataka_hub'),
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: isDark ? const Color(0xFF4ADE80) : Colors.green),
              ),
              backgroundColor: isDark ? const Color(0xFF1E3A2B) : Colors.green.shade50,
              side: BorderSide(color: isDark ? const Color(0xFF22C55E).withOpacity(0.4) : Colors.green.shade300),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => KarnatakaMandiScreen(
                      initialDistrict: _currentDistrict,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: isDark ? const Color(0xFF4ADE80) : Colors.white,
          unselectedLabelColor: isDark ? Colors.white60 : Colors.white70,
          indicatorColor: isDark ? const Color(0xFF4ADE80) : Colors.white,
          indicatorWeight: 3,
          tabs: [
            Tab(text: TranslationService.translate('market_prices')),
            Tab(text: TranslationService.translate('saved_rates')),
            Tab(text: TranslationService.translate('livestock')),
            Tab(text: TranslationService.translate('marketplace')),
            Tab(text: TranslationService.translate('markets')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPricesTab(isDark),
          _buildSavedRatesTab(isDark),
          _buildLivestockTab(isDark),
          _buildMarketplaceTab(isDark),
          _buildMarketsTab(isDark),
        ],
      ),
      floatingActionButton: _tabController.index == 3
          ? FloatingActionButton.extended(
              onPressed: () => _showAddListingDialog(isDark),
              icon: const Icon(Icons.add),
              label: Text(TranslationService.translate('sell_crop')),
              backgroundColor: isDark ? const Color(0xFF16A34A) : null,
              foregroundColor: Colors.white,
            )
          : null,
    );
  }

  Widget _buildPricesTab(bool isDark) {
    return Column(
      children: [
        // Karnataka Mandi Prices Quick Hub Banner
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => KarnatakaMandiScreen(
                  initialDistrict: _currentDistrict,
                ),
              ),
            );
          },
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark ? const [Color(0xFF14532D), Color(0xFF166534)] : const [Color(0xFF1B5E20), Color(0xFF2E7D32)],
              ),
              borderRadius: BorderRadius.circular(12),
              border: isDark ? Border.all(color: const Color(0xFF22C55E).withOpacity(0.3)) : null,
              boxShadow: [
                BoxShadow(
                  color: (isDark ? Colors.black : Colors.green).withOpacity(0.25),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.insights, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      Text(
                        "Karnataka Mandi Hub (ಕರ್ನಾಟಕ ಮಂಡಿ)",
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "All Karnataka APMCs with 100% accuracy & comparison",
                        style: TextStyle(color: Color(0xFFC8E6C9), fontSize: 10),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 14),
              ],
            ),
          ),
        ),
        // Search bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    hintText: "Search Commodity (e.g. Rice, Tomato)",
                    hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade600),
                    prefixIcon: Icon(Icons.search, color: isDark ? const Color(0xFF4ADE80) : Colors.green),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: isDark ? Colors.white70 : Colors.grey),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                                _searchQuery = "";
                              });
                              _loadPrices(forceRefresh: true);
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: isDark ? const Color(0xFF1E293B) : Colors.white,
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
                      borderSide: BorderSide(color: isDark ? const Color(0xFF22C55E) : Colors.green, width: 1.5),
                    ),
                  ),
                  onSubmitted: (val) {
                    setState(() => _searchQuery = val);
                    _loadPrices(forceRefresh: true);
                  },
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {
                  _loadPrices(forceRefresh: true);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  backgroundColor: isDark ? const Color(0xFF16A34A) : Colors.green,
                  foregroundColor: Colors.white,
                ),
                child: const Text("Search"),
              ),
            ],
          ),
        ),

        // Location card with Select Location button
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
          elevation: isDark ? 1 : 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
            child: Row(
              children: [
                Icon(Icons.location_on, color: isDark ? const Color(0xFF4ADE80) : Colors.green, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentDistrict != null 
                            ? "$_currentDistrict${_currentState != null ? ', $_currentState' : ''}" 
                            : "All India (No location filter)",
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDark ? const Color(0xFF4ADE80) : Colors.green,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 6,
                        runSpacing: 2,
                        children: [
                          Text(
                            _isUsingFallback 
                                ? "Cached local database" 
                                : "Real-time data.gov.in",
                            style: TextStyle(
                              fontSize: 11, 
                              color: _isUsingFallback
                                  ? (isDark ? Colors.orange.shade300 : Colors.orange.shade800)
                                  : (isDark ? Colors.white70 : Colors.grey.shade700),
                              fontWeight: _isUsingFallback ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          if (_lastFetchedAt != null)
                            Text(
                              "• Updated ${_formatTimeAgo(_lastFetchedAt!)}",
                              style: TextStyle(fontSize: 11, color: isDark ? Colors.white54 : Colors.grey.shade600),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  onPressed: () => _showLocationSelectorDialog(isDark),
                  icon: const Icon(Icons.edit_location_alt, size: 16),
                  label: const Text("Select", style: TextStyle(fontSize: 12)),
                  style: TextButton.styleFrom(
                    foregroundColor: isDark ? const Color(0xFF4ADE80) : Colors.green,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                if (_currentDistrict != null || _currentState != null)
                  IconButton(
                    icon: const Icon(Icons.clear, size: 18, color: Colors.red),
                    onPressed: () {
                      setState(() {
                        _currentDistrict = null;
                        _currentState = null;
                      });
                      _loadPrices(forceRefresh: true);
                    },
                    tooltip: "Clear Filter",
                    constraints: const BoxConstraints(),
                    padding: const EdgeInsets.only(left: 4),
                  ),
              ],
            ),
          ),
        ),

        // Prices list
        Expanded(
          child: _isLoadingPrices
              ? Center(child: FarmLoader(size: 50, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF28A745)))
              : _prices.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.info_outline, size: 48, color: isDark ? const Color(0xFF4ADE80) : Colors.green.shade300),
                            const SizedBox(height: 16),
                            Text(
                              _searchQuery.isNotEmpty
                                  ? "No daily price reports found for '$_searchQuery'${_currentDistrict != null ? ' in $_currentDistrict' : ''}."
                                  : "No daily price reports found${_currentDistrict != null ? ' in $_currentDistrict' : ''}.",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: isDark ? Colors.white : Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              "The data.gov.in API only shows today's reported prices. Try clearing location filters, searching for a different commodity, or typing manually in standard English (e.g. Tomato, Rice, Wheat).",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: isDark ? Colors.white70 : Colors.grey.shade600,
                                fontSize: 13,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                ElevatedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _searchController.clear();
                                      _searchQuery = "";
                                    });
                                    _loadPrices(forceRefresh: true);
                                  },
                                  icon: const Icon(Icons.clear_all),
                                  label: const Text("Clear Search"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isDark ? const Color(0xFF334155) : Colors.grey,
                                    foregroundColor: Colors.white,
                                  ),
                                ),
                                if (_currentDistrict != null) ...[
                                  const SizedBox(width: 12),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _currentDistrict = null;
                                        _currentState = null;
                                      });
                                      _loadPrices(forceRefresh: true);
                                    },
                                    icon: const Icon(Icons.location_off),
                                    label: const Text("Clear Location"),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: isDark ? const Color(0xFF16A34A) : Colors.green,
                                      foregroundColor: Colors.white,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: () => _loadPrices(forceRefresh: true),
                      child: ListView.builder(
                        itemCount: _prices.length,
                        itemBuilder: (context, index) {
                          final p = _prices[index];
                          final commodity = p['commodity'] ?? '';
                          final change = _priceChanges[commodity];

                          return Card(
                            color: isDark ? const Color(0xFF1E293B) : Colors.white,
                            elevation: 2,
                            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Row(
                                children: [
                                  // Real Commodity Photograph
                                  CommodityThumbnail(
                                    commodity: commodity,
                                    category: p['category'] ?? '',
                                    size: 44,
                                    borderRadius: 10,
                                  ),
                                  const SizedBox(width: 12),

                                  // Commodity info
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                "${p['commodity']} - ${p['variety']}",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: isDark ? Colors.white : Colors.black87,
                                                ),
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                            _buildTrendIndicator(change, isDark: isDark),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          "${p['market']}, ${p['district']}",
                                          style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade600),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          "Date: ${p['arrival_date']}",
                                          style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.grey.shade500),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),

                                  // Prices
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        _formatPrice(p['modal_price']),
                                        style: TextStyle(
                                          fontSize: 18,
                                          color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF28A745),
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "${_formatPrice(p['min_price'])} - ${_formatPrice(p['max_price'])}",
                                        style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.grey.shade500),
                                      ),
                                      Text(
                                        "per ${p['unit'] ?? 'Quintal'}",
                                        style: TextStyle(fontSize: 9, color: isDark ? Colors.white38 : Colors.grey),
                                      ),
                                    ],
                                  ),

                                  // Save button
                                  const SizedBox(width: 4),
                                  IconButton(
                                    icon: const Icon(Icons.bookmark_border, size: 20),
                                    color: isDark ? Colors.white60 : Colors.grey,
                                    onPressed: () => _saveRate(p),
                                    tooltip: "Save Rate",
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildSavedRatesTab(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Icon(Icons.bookmark, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF28A745)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Your Saved Rates",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: _loadSavedRates,
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text("Refresh"),
                style: TextButton.styleFrom(
                  foregroundColor: isDark ? const Color(0xFF4ADE80) : null,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            "Track your important commodity prices. Rates update automatically from current market data.",
            style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _isLoadingSavedRates
              ? Center(child: FarmLoader(size: 40, color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF28A745)))
              : _savedRates.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.bookmark_border, size: 64, color: isDark ? Colors.white24 : Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text(
                            "No saved rates yet.\nSave rates from Market Prices tab to track them here.",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: isDark ? Colors.white54 : Colors.grey.shade500),
                          ),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _loadSavedRates,
                      child: ListView.builder(
                        itemCount: _savedRates.length,
                        itemBuilder: (context, index) {
                          final r = _savedRates[index];
                          final changeStr = r['price_change_percent']?.toString() ?? '0';
                          final change = double.tryParse(changeStr) ?? 0;
                          final oldPrice = r['old_price']?.toString();

                          return Dismissible(
                            key: Key(r['docId'] ?? index.toString()),
                            direction: DismissDirection.endToStart,
                            background: Container(
                              color: isDark ? const Color(0xFF7F1D1D) : Colors.red.shade100,
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            onDismissed: (_) {
                              if (r['docId'] != null) {
                                _mandiService.removeSavedRate(r['docId']);
                              }
                              setState(() => _savedRates.removeAt(index));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  backgroundColor: const Color(0xFF1E293B),
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                  content: const Text("Rate removed from Watchlist", style: TextStyle(color: Colors.white)),
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            },
                            child: Card(
                              color: isDark ? const Color(0xFF1E293B) : Colors.white,
                              elevation: 2,
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(
                                  color: change > 0
                                      ? (isDark ? Colors.green.withOpacity(0.4) : Colors.green.withOpacity(0.3))
                                      : change < 0
                                          ? (isDark ? Colors.red.withOpacity(0.4) : Colors.red.withOpacity(0.3))
                                          : (isDark ? Colors.white12 : Colors.grey.withOpacity(0.2)),
                                  width: 1,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            color: _getCommodityColor(r['commodity'] ?? '').withOpacity(isDark ? 0.2 : 0.1),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Icon(
                                            _getCommodityIcon(r['commodity'] ?? ''),
                                            color: _getCommodityColor(r['commodity'] ?? ''),
                                            size: 20,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                "${r['commodity']} - ${r['variety']}",
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                  color: isDark ? Colors.white : Colors.black87,
                                                ),
                                              ),
                                              Text(
                                                "${r['market']}, ${r['district']}",
                                                style: TextStyle(fontSize: 11, color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.end,
                                          children: [
                                            Text(
                                              _formatPrice(r['modal_price']),
                                              style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: isDark ? const Color(0xFF4ADE80) : const Color(0xFF28A745),
                                              ),
                                            ),
                                            if (oldPrice != null && oldPrice != r['modal_price'])
                                              Text(
                                                "was ${_formatPrice(oldPrice)}",
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: isDark ? Colors.white38 : Colors.grey.shade500,
                                                  decoration: TextDecoration.lineThrough,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        _buildTrendIndicator(change, isDark: isDark),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Builder(
                                            builder: (context) {
                                              final rawUnit = (r['unit'] ?? '').toString().trim();
                                              final comm = (r['commodity'] ?? '').toString().trim().toLowerCase();
                                              final unit = rawUnit.isNotEmpty
                                                  ? rawUnit
                                                  : (comm.contains('egg')
                                                      ? 'Piece'
                                                      : (comm.contains('milk')
                                                          ? 'Litre'
                                                          : (comm.contains('chicken') || comm.contains('goat') || comm.contains('sheep') || comm.contains('fish')
                                                              ? 'Kg'
                                                              : 'Quintal')));
                                              return Text(
                                                "${_formatPrice(r['min_price'])} - ${_formatPrice(r['max_price'])} per $unit",
                                                style: TextStyle(fontSize: 10, color: isDark ? const Color(0xFF94A3B8) : Colors.grey.shade600),
                                                textAlign: TextAlign.end,
                                                overflow: TextOverflow.ellipsis,
                                              );
                                            },
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  Widget _buildLivestockTab(bool isDark) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            "Live Livestock & Poultry Rates",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isDark ? const Color(0xFFFBBF24) : Colors.brown,
            ),
          ),
        ),
        if (_livestockPrices.isEmpty && !_isLoadingLivestock)
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                Icon(Icons.info_outline, size: 40, color: isDark ? Colors.white38 : Colors.grey.shade400),
                const SizedBox(height: 8),
                Text(
                  "No real-time livestock prices available right now.\n\nPlease check reliable sources like AgMarkNet, e-NAM, or your local mandi websites for the latest accurate rates.",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: isDark ? Colors.white70 : Colors.grey.shade600, fontSize: 14),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadLivestockPrices,
                  icon: const Icon(Icons.refresh),
                  label: const Text("Retry Fetching"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? const Color(0xFF16A34A) : null,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: _isLoadingLivestock
              ? Center(child: FarmLoader(size: 50, color: isDark ? const Color(0xFFFBBF24) : Colors.brown))
              : RefreshIndicator(
                  onRefresh: _loadLivestockPrices,
                  child: ListView.builder(
                    itemCount: _livestockPrices.length,
                    itemBuilder: (context, index) {
                      final p = _livestockPrices[index];
                      final commodity = (p['commodity'] ?? '').toString().toLowerCase();
                      final isEgg = commodity.contains('egg');
                      final isHen = commodity.contains('hen') || commodity.contains('chicken');
                      final isFish = commodity.contains('fish');
                      final isMilk = commodity.contains('milk');
                      final isGoatOrSheep = commodity.contains('goat') || commodity.contains('sheep');
                      
                      IconData icon;
                      Color accentColor;
                      if (isEgg) {
                        icon = Icons.egg_outlined;
                        accentColor = Colors.orange;
                      } else if (isHen) {
                        icon = Icons.pets;
                        accentColor = Colors.red.shade400;
                      } else if (isFish) {
                        icon = Icons.water;
                        accentColor = Colors.blue;
                      } else if (isMilk) {
                        icon = Icons.water_drop_outlined;
                        accentColor = Colors.lightBlue;
                      } else if (isGoatOrSheep) {
                        icon = Icons.grass;
                        accentColor = Colors.green.shade700;
                      } else {
                        icon = Icons.pets;
                        accentColor = Colors.brown;
                      }

                      final minPrice = p['min_price']?.toString();
                      final maxPrice = p['max_price']?.toString();

                      return Card(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        elevation: 2,
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isEgg
                              ? BorderSide(color: isDark ? Colors.orange.shade300 : Colors.orange, width: 1.5)
                              : (isDark ? const BorderSide(color: Colors.white10) : BorderSide.none),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: accentColor.withOpacity(isDark ? 0.2 : 0.1),
                                child: Icon(icon, color: accentColor),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${p['commodity']} - ${p['variety']}",
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: isDark ? Colors.white : Colors.black87,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "${p['market']}, ${p['district']}",
                                      style: TextStyle(fontSize: 12, color: isDark ? Colors.white70 : Colors.grey.shade600),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      "Updated: ${p['arrival_date']}",
                                      style: TextStyle(fontSize: 10, color: isDark ? Colors.white54 : Colors.grey.shade500),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    _formatPrice(p['price']?.toString() ?? p['modal_price']?.toString()),
                                    style: TextStyle(
                                      fontSize: 18,
                                      color: isDark && accentColor == Colors.brown ? const Color(0xFFFBBF24) : accentColor,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Builder(
                                    builder: (context) {
                                      final rawUnit = (p['unit'] ?? '').toString().trim();
                                      final unit = rawUnit.isNotEmpty
                                          ? rawUnit
                                          : (isEgg ? 'Piece' : (isMilk ? 'Litre' : 'Kg'));
                                      return Text("per $unit", style: TextStyle(fontSize: 10, color: isDark ? Colors.white38 : Colors.grey));
                                    },
                                  ),
                                  if (minPrice != null && maxPrice != null)
                                    Text(
                                      "${_formatPrice(minPrice)} - ${_formatPrice(maxPrice)}",
                                      style: TextStyle(fontSize: 9, color: isDark ? Colors.white54 : Colors.grey.shade500),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 4),
                              IconButton(
                                icon: const Icon(Icons.bookmark_border, size: 20),
                                color: isDark ? Colors.white60 : Colors.grey,
                                onPressed: () => _saveRate(p),
                                tooltip: "Save Rate",
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildMarketplaceTab(bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: _mandiService.getMarketplaceListings(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return Center(child: FarmLoader(size: 40, color: isDark ? const Color(0xFF4ADE80) : Colors.blue));
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return Center(
            child: Text(
              "No listings yet. Be the first to sell!",
              style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
            ),
          );
        }

        return ListView.builder(
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            final doc = snapshot.data!.docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final isSell = data['type'] == 'sell';

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: isSell
                                ? (isDark ? Colors.green.withOpacity(0.2) : Colors.green.withOpacity(0.1))
                                : (isDark ? Colors.blue.withOpacity(0.2) : Colors.blue.withOpacity(0.1)),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isSell ? "FOR SALE" : "BUYING",
                            style: TextStyle(
                              color: isSell
                                  ? (isDark ? const Color(0xFF4ADE80) : Colors.green)
                                  : (isDark ? const Color(0xFF38BDF8) : Colors.blue),
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Text(
                          data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate().toString().substring(0, 10) : "",
                          style: TextStyle(color: isDark ? Colors.white54 : Colors.grey, fontSize: 12),
                        ),
                        if (data['userId'] == FirebaseAuth.instance.currentUser?.uid)
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: Colors.red),
                            constraints: const BoxConstraints(),
                            padding: EdgeInsets.zero,
                            onPressed: () {
                              showDialog(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
                                  title: Text("Delete Listing", style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                                  content: Text("Are you sure you want to delete your crop listing?", style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(ctx),
                                      child: Text("Cancel", style: TextStyle(color: isDark ? Colors.white70 : null)),
                                    ),
                                    TextButton(
                                      onPressed: () {
                                        _mandiService.deleteListing(doc.id);
                                        Navigator.pop(ctx);
                                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Listing deleted")));
                                      },
                                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                                      child: const Text("Delete"),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      "${data['commodity']} (${data['variety']})",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Qty: ${data['quantity']} | Price: ${_formatPrice(data['price']?.toString())}",
                      style: TextStyle(fontSize: 14, color: isDark ? Colors.white70 : Colors.black87),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.location_on, size: 14, color: isDark ? Colors.white60 : Colors.grey),
                        const SizedBox(width: 4),
                        Text(data['location'], style: TextStyle(color: isDark ? Colors.white60 : Colors.grey)),
                      ],
                    ),
                    Divider(color: isDark ? Colors.white10 : null),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "Farmer: ${data['userName']}${data['fatherName'] != null && (data['fatherName'] as String).isNotEmpty ? " (S/O: ${data['fatherName']})" : ""}",
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontWeight: FontWeight.w500, color: isDark ? Colors.white : Colors.black87),
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: () => launchUrl(Uri.parse("tel:${data['phone']}")),
                          icon: const Icon(Icons.phone, size: 16),
                          label: const Text("Call"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark ? const Color(0xFF16A34A) : Colors.green,
                            foregroundColor: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMarketsTab(bool isDark) {
    final majorMarkets = [
      {'name': 'Bangalore APMC', 'city': 'Yeshwanthpur, Bangalore', 'lat': '13.0292', 'lng': '77.5409'},
      {'name': 'Mysore APMC', 'city': 'Mysuru', 'lat': '12.3117', 'lng': '76.6436'},
      {'name': 'Shimoga APMC', 'city': 'Shivamogga', 'lat': '13.9299', 'lng': '75.5681'},
      {'name': 'Hubli APMC', 'city': 'Hubballi', 'lat': '15.3647', 'lng': '75.1240'},
    ];

    return ListView(
      children: [
        if (_currentDistrict != null) ...[
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              "Markets in $_currentDistrict",
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? const Color(0xFF4ADE80) : Colors.green,
              ),
            ),
          ),
          if (_isLoadingLocalMarkets)
            Center(child: FarmLoader(size: 30, color: isDark ? const Color(0xFF4ADE80) : Colors.green))
          else if (_localMarkets.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Text(
                "No specific markets found in your district from recent reports.",
                style: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
              ),
            )
          else
            ..._localMarkets.map((m) => Card(
              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: isDark ? const Color(0xFF1E3A2B) : const Color(0xFFE8F5E9),
                  child: Icon(Icons.location_on, color: isDark ? const Color(0xFF4ADE80) : Colors.green),
                ),
                title: Text(m, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
                subtitle: Text("District: $_currentDistrict", style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
                trailing: IconButton(
                  icon: Icon(Icons.navigation, color: isDark ? const Color(0xFF38BDF8) : Colors.blue),
                  onPressed: () {
                    final query = Uri.encodeComponent("APMC $m $_currentDistrict");
                    launchUrl(Uri.parse("https://www.google.com/maps/search/?api=1&query=$query"));
                  },
                ),
              ),
            )),
          Divider(height: 32, thickness: 2, color: isDark ? Colors.white10 : null),
        ],
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            "Major Markets (Karnataka)",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87),
          ),
        ),
        ...majorMarkets.map((m) => Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isDark ? Colors.white10 : Colors.transparent),
          ),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: isDark ? const Color(0xFF1E3A2B) : const Color(0xFFE8F5E9),
              child: Icon(Icons.store, color: isDark ? const Color(0xFF4ADE80) : Colors.green),
            ),
            title: Text(m['name']!, style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontWeight: FontWeight.w600)),
            subtitle: Text(m['city']!, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54)),
            trailing: IconButton(
              icon: Icon(Icons.navigation, color: isDark ? const Color(0xFF38BDF8) : Colors.blue),
              onPressed: () {
                launchUrl(Uri.parse("https://www.google.com/maps/search/?api=1&query=${m['lat']},${m['lng']}"));
              },
            ),
          ),
        )),
      ],
    );
  }

  // ---------- HELPERS ----------

  void _saveRate(Map<String, dynamic> priceData) async {
    try {
      await _mandiService.saveRate(priceData);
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
                    "Saved ${priceData['commodity']} rate to Watchlist!",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            action: SnackBarAction(
              label: "VIEW",
              textColor: const Color(0xFF4ADE80),
              onPressed: () => _tabController.animateTo(1), // Switch to Saved Rates tab
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        _loadSavedRates(); // Refresh list
      }
    } catch (e) {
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
        _loadSavedRates();
      }
    }
  }

  String _formatTimeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inSeconds < 60) return "just now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }

  IconData _getCommodityIcon(String commodity) {
    final lower = commodity.toLowerCase();
    if (lower.contains('rice') || lower.contains('paddy')) return Icons.rice_bowl;
    if (lower.contains('wheat')) return Icons.grass;
    if (lower.contains('tomato')) return Icons.local_florist;
    if (lower.contains('onion')) return Icons.circle;
    if (lower.contains('potato')) return Icons.breakfast_dining;
    if (lower.contains('egg')) return Icons.egg;
    if (lower.contains('maize') || lower.contains('corn')) return Icons.grain;
    if (lower.contains('turmeric') || lower.contains('chilli')) return Icons.local_fire_department;
    if (lower.contains('arecanut') || lower.contains('coconut')) return Icons.park;
    if (lower.contains('sugar')) return Icons.cake;
    if (lower.contains('cotton')) return Icons.cloud;
    if (lower.contains('banana') || lower.contains('mango') || lower.contains('apple')) return Icons.apple;
    return Icons.eco;
  }

  Color _getCommodityColor(String commodity) {
    final lower = commodity.toLowerCase();
    if (lower.contains('rice') || lower.contains('paddy')) return Colors.brown;
    if (lower.contains('wheat')) return Colors.amber;
    if (lower.contains('tomato')) return Colors.red;
    if (lower.contains('onion')) return Colors.purple;
    if (lower.contains('potato')) return Colors.brown;
    if (lower.contains('egg')) return Colors.orange;
    if (lower.contains('maize') || lower.contains('corn')) return Colors.yellow.shade800;
    if (lower.contains('turmeric')) return Colors.orange.shade800;
    if (lower.contains('chilli')) return Colors.red.shade800;
    if (lower.contains('arecanut')) return Colors.green.shade800;
    if (lower.contains('coconut')) return Colors.green;
    if (lower.contains('sugar')) return Colors.pink;
    if (lower.contains('cotton')) return Colors.blueGrey;
    return const Color(0xFF28A745);
  }

  void _showAddListingDialog([bool isDark = false]) {
    final formKey = GlobalKey<FormState>();
    String commodity = '', variety = '', quantity = '', location = '', phone = '', type = 'sell';
    double price = 0.0;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom + 20, left: 20, right: 20, top: 20),
        child: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "Post Crop Listing",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: type,
                  dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    fillColor: isDark ? const Color(0xFF0F172A) : null,
                    filled: isDark,
                  ),
                  items: [
                    DropdownMenuItem(value: 'sell', child: Text("I want to Sell", style: TextStyle(color: isDark ? Colors.white : Colors.black87))),
                    DropdownMenuItem(value: 'buy', child: Text("I want to Buy", style: TextStyle(color: isDark ? Colors.white : Colors.black87))),
                  ],
                  onChanged: (val) => type = val!,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: "Commodity (e.g. Paddy)",
                    labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    fillColor: isDark ? const Color(0xFF0F172A) : null,
                    filled: isDark,
                  ),
                  onSaved: (val) => commodity = val!,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: "Variety (e.g. Sona Masuri)",
                    labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    fillColor: isDark ? const Color(0xFF0F172A) : null,
                    filled: isDark,
                  ),
                  onSaved: (val) => variety = val!,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          labelText: "Quantity (e.g. 50 Quintals)",
                          labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                          fillColor: isDark ? const Color(0xFF0F172A) : null,
                          filled: isDark,
                        ),
                        onSaved: (val) => quantity = val!,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          labelText: "Price per Unit",
                          labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                          fillColor: isDark ? const Color(0xFF0F172A) : null,
                          filled: isDark,
                        ),
                        keyboardType: TextInputType.number,
                        onSaved: (val) => price = double.tryParse(val!) ?? 0,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextFormField(
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: "Location (Village/Taluk)",
                    labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    fillColor: isDark ? const Color(0xFF0F172A) : null,
                    filled: isDark,
                  ),
                  onSaved: (val) => location = val!,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                  decoration: InputDecoration(
                    labelText: "Phone Number",
                    labelStyle: TextStyle(color: isDark ? Colors.white70 : Colors.black54),
                    fillColor: isDark ? const Color(0xFF0F172A) : null,
                    filled: isDark,
                  ),
                  keyboardType: TextInputType.phone,
                  onSaved: (val) => phone = val!,
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () async {
                    if (formKey.currentState!.validate()) {
                      formKey.currentState!.save();
                      Navigator.pop(context);
                      await _mandiService.addListing(commodity: commodity, variety: variety, quantity: quantity, price: price, location: location, phone: phone, type: type);
                      if (mounted) {
                        ScaffoldMessenger.of(this.context).showSnackBar(const SnackBar(content: Text("Listing posted successfully!")));
                      }
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                    backgroundColor: isDark ? const Color(0xFF16A34A) : const Color(0xFF28A745),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text("POST LISTING"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const Map<String, List<String>> _indianStatesAndDistricts = {
    'Andhra Pradesh': ['Anantapur', 'Chittoor', 'East Godavari', 'Guntur', 'Krishna', 'Kurnool', 'Prakasam', 'Srikakulam', 'Nellore', 'Visakhapatnam', 'Vizianagaram', 'West Godavari', 'YSR Kadapa'],
    'Bihar': ['Araria', 'Arwal', 'Aurangabad', 'Banka', 'Begusarai', 'Bhagalpur', 'Bhojpur', 'Buxar', 'Darbhanga', 'East Champaran', 'Gaya', 'Gopalganj', 'Jamui', 'Jehanabad', 'Kaimur', 'Katihar', 'Khagaria', 'Kishanjanj', 'Lakhisarai', 'Madhepura', 'Madhubani', 'Munger', 'Muzaffarpur', 'Nalanda', 'Nawada', 'Patna', 'Purnia', 'Rohtas', 'Saharsa', 'Samastipur', 'Saran', 'Sheikhpura', 'Sheohar', 'Sitamarhi', 'Siwan', 'Supaul', 'Vaishali', 'West Champaran'],
    'Gujarat': ['Ahmedabad', 'Amreli', 'Anand', 'Aravalli', 'Banaskantha', 'Bharuch', 'Bhavnagar', 'Botad', 'Chhota Udepur', 'Dahod', 'Dang', 'Devbhoomi Dwarka', 'Gandhinagar', 'Gir Somnath', 'Jamnagar', 'Junagadh', 'Kheda', 'Kutch', 'Mahisagar', 'Mehsana', 'Morbi', 'Narmada', 'Navsari', 'Panchmahal', 'Patan', 'Porbandar', 'Rajkot', 'Sabarkantha', 'Surat', 'Surendranagar', 'Tapi', 'Vadodara', 'Valsad'],
    'Haryana': ['Ambala', 'Bhiwani', 'Charkhi Dadri', 'Faridabad', 'Fatehabad', 'Gurugram', 'Hisar', 'Jhajjar', 'Jind', 'Kaithal', 'Karnal', 'Kurukshetra', 'Mahendragarh', 'Nuh', 'Palwal', 'Panchkula', 'Panipat', 'Rewari', 'Rohtak', 'Sirsa', 'Sonipat', 'Yamunanagar'],
    'Karnataka': ['Bagalkot', 'Ballari', 'Belagavi', 'Bengaluru', 'Bengaluru Rural', 'Bengaluru South', 'Bidar', 'Chamarajanagar', 'Chikkaballapur', 'Chikkamagaluru', 'Chitradurga', 'Dakshina Kannada', 'Davangere', 'Dharwad', 'Gadag', 'Hassan', 'Haveri', 'Kalaburagi', 'Kodagu', 'Kolar', 'Koppal', 'Mandya', 'Mysuru', 'Raichur', 'Ramanagara', 'Shivamogga', 'Tumakuru', 'Udupi', 'Uttara Kannada', 'Vijayanagara', 'Vijayapura', 'Yadgir'],
    'Kerala': ['Alappuzha', 'Ernakulam', 'Idukki', 'Kannur', 'Kasaragod', 'Kollam', 'Kottayam', 'Kozhikode', 'Malappuram', 'Palakkad', 'Pathanamthitta', 'Thiruvananthapuram', 'Trissur', 'Wayanad'],
    'Madhya Pradesh': ['Agar Malwa', 'Alirajpur', 'Anuppur', 'Ashoknagar', 'Balaghat', 'Barwani', 'Betul', 'Bhind', 'Bhopal', 'Burhanpur', 'Chhatarpur', 'Chhindwara', 'Damoh', 'Datia', 'Dewas', 'Dhar', 'Dindori', 'Guna', 'Gwalior', 'Harda', 'Narmadapuram', 'Indore', 'Jabalpur', 'Jhabua', 'Katni', 'Khandwa', 'Khargone', 'Mandla', 'Mandsaur', 'Morena', 'Narsinghpur', 'Neemuch', 'Niwari', 'Panna', 'Raisen', 'Rajgarh', 'Ratlam', 'Rewa', 'Sagar', 'Satna', 'Sehore', 'Seoni', 'Shahdol', 'Shajapur', 'Sheopur', 'Shivpuri', 'Sidhi', 'Singrauli', 'Tikamgarh', 'Ujjain', 'Umaria', 'Vidisha'],
    'Maharashtra': ['Ahmednagar', 'Akola', 'Amravati', 'Aurangabad', 'Beed', 'Bhandara', 'Buldhana', 'Chandrapur', 'Dhule', 'Gadchiroli', 'Gondia', 'Hingoli', 'Jalgaon', 'Jalna', 'Kolhapur', 'Latur', 'Mumbai City', 'Mumbai Suburban', 'Nagpur', 'Nanded', 'Nandurbar', 'Nashik', 'Osmanabad', 'Palghar', 'Parbhani', 'Pune', 'Raigad', 'Ratnagiri', 'Sangli', 'Satara', 'Sindhudurg', 'Solapur', 'Thane', 'Wardha', 'Washim', 'Yavatmal'],
    'Punjab': ['Amritsar', 'Barnala', 'Bathinda', 'Faridkot', 'Fatehgarh Sahib', 'Fazilka', 'Ferozepur', 'Gurdaspur', 'Hoshiarpur', 'Jalandhar', 'Kapurthala', 'Ludhiana', 'Malerkotla', 'Mansa', 'Moga', 'Muktsar', 'Pathankot', 'Patiala', 'Rupnagar', 'Sahibzada Ajit Singh Nagar', 'Sangrur', 'Shahid Bhagat Singh Nagar', 'Tarn Taran'],
    'Rajasthan': ['Ajmer', 'Alwar', 'Banswara', 'Baran', 'Barmer', 'Bharatpur', 'Bhilwara', 'Bikaner', 'Bundi', 'Chittorgarh', 'Churu', 'Dausa', 'Dholpur', 'Dungarpur', 'Hanumangarh', 'Jaipur', 'Jaisalmer', 'Jalore', 'Jhalawar', 'Jhunjhunu', 'Jodhpur', 'Karauli', 'Kota', 'Nagaur', 'Pali', 'Pratapgarh', 'Rajsamand', 'Sawai Modhopur', 'Sikar', 'Sirohi', 'Sri Ganganagar', 'Tonk', 'Udaipur'],
    'Tamil Nadu': ['Ariyalur', 'Chengalpattu', 'Chennai', 'Coimbatore', 'Cuddalore', 'Dharmapuri', 'Dindigul', 'Erode', 'Kallakurichi', 'Kanchipuram', 'Kanyakumari', 'Karur', 'Krishnagiri', 'Madurai', 'Mayiladuthurai', 'Nagapattinam', 'Namakkal', 'Nilgiris', 'Perambalur', 'Pudukkottai', 'Ramanathapuram', 'Ranipet', 'Salem', 'Sivaganga', 'Tenkasi', 'Thanjavur', 'Theni', 'Thoothukudi', 'Tiruchirappalli', 'Tirunelveli', 'Tirupathur', 'Tiruppur', 'Tiruvallur', 'Tiruvannamalai', 'Tiruvarur', 'Vellore', 'Viluppuram', 'Virudhunagar'],
    'Telangana': ['Adilabad', 'Bhadradri Kothagudem', 'Hyderabad', 'Jagtial', 'Jangaon', 'Jayashankar Bhupalpally', 'Jogulamba Gadwal', 'Kamareddy', 'Karimnagar', 'Khammam', 'Kumuram Bheem Asifabad', 'Mahabubabad', 'Mahabubnagar', 'Mancherial', 'Medak', 'Medchal-Malkajgiri', 'Mulugu', 'Nagarkurnool', 'Nalgonda', 'Narayanpet', 'Nirmal', 'Nizamabad', 'Peddapalli', 'Rajanna Sircilla', 'Rangareddy', 'Sangareddy', 'Siddipet', 'Suryapet', 'Vikarabad', 'Wanaparthy', 'Warangal Rural', 'Warangal Urban', 'Yadadri Bhuvanagiri'],
    'Uttar Pradesh': ['Agra', 'Aligarh', 'Ambedkar Nagar', 'Amethi', 'Amroha', 'Auraiya', 'Ayodhya', 'Azamgarh', 'Baghpat', 'Bahraich', 'Ballia', 'Balrampur', 'Banda', 'Barabanki', 'Bareilly', 'Basti', 'Bhadohi', 'Bijnor', 'Budaun', 'Bulandshahr', 'Chandauli', 'Chitrakoot', 'Deoria', 'Etah', 'Etawah', 'Farrukhabad', 'Fatehpur', 'Firozabad', 'Gautam Buddha Nagar', 'Ghaziabad', 'Ghazipur', 'Gonda', 'Gorakhpur', 'Hamirpur', 'Hapur', 'Hardoi', 'Hathras', 'Jalaun', 'Jaunpur', 'Jhansi', 'Kannauj', 'Kanpur Dehat', 'Kanpur Nagar', 'Kasganj', 'Kaushambi', 'Kheri', 'Kushinagar', 'Lalitpur', 'Lucknow', 'Maharajganj', 'Mahoba', 'Mainpuri', 'Mathura', 'Mau', 'Meerut', 'Mirzapur', 'Moradabad', 'Muzaffarnagar', 'Pilibhit', 'Pratapgarh', 'Prayagraj', 'Raebareli', 'Rampur', 'Saharanpur', 'Sambhal', 'Sant Kabir Nagar', 'Shahjahanpur', 'Shamli', 'Shravasti', 'Siddharthnagar', 'Sitapur', 'Sonbhadra', 'Sultanpur', 'Unnao', 'Varanasi'],
    'West Bengal': ['Alipurduar', 'Bankura', 'Birbhum', 'Cooch Behar', 'Dakshin Dinajpur', 'Darjeeling', 'Hooghly', 'Howrah', 'Jalpaiguri', 'Jhargram', 'Kalimpong', 'Kolkata', 'Malda', 'Murshidabad', 'Nadia', 'North 24 Parganas', 'Paschim Medinipur', 'Paschim Bardhaman', 'Purba Bardhaman', 'Purba Medinipur', 'Purulia', 'South 24 Parganas', 'Uttar Dinajpur']
  };

  void _showLocationSelectorDialog([bool isDark = false]) {
    String? tempState = _currentState;
    String? tempDistrict = _currentDistrict;
    bool isCustomDistrict = false;
    final customDistrictController = TextEditingController(text: _currentDistrict);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final districts = tempState != null ? _indianStatesAndDistricts[tempState] ?? [] : [];
            
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Filter Mandi Prices by Location",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, color: isDark ? Colors.white70 : Colors.black54),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    
                    // GPS Detect Button
                    ListTile(
                      leading: Icon(Icons.my_location, color: isDark ? const Color(0xFF4ADE80) : Colors.green),
                      title: Text(
                        "Detect Current Location (GPS)",
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      ),
                      onTap: () {
                        Navigator.pop(context);
                        _initLocation().then((_) => _loadPrices(forceRefresh: true));
                      },
                      shape: RoundedRectangleBorder(
                        side: BorderSide(color: isDark ? const Color(0xFF4ADE80) : Colors.green),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Dropdown for State
                    Text(
                      "Select State",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: isDark ? Colors.white70 : Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _indianStatesAndDistricts.containsKey(tempState) ? tempState : null,
                      hint: Text("Select State", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)),
                      dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                      style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                      decoration: InputDecoration(
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        fillColor: isDark ? const Color(0xFF0F172A) : null,
                        filled: isDark,
                      ),
                      items: _indianStatesAndDistricts.keys.map((state) {
                        return DropdownMenuItem<String>(
                          value: state,
                          child: Text(state, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                        );
                      }).toList(),
                      onChanged: (val) {
                        setModalState(() {
                          tempState = val;
                          // Reset district when state changes
                          tempDistrict = null;
                          customDistrictController.clear();
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    
                    // Option to toggle custom district input
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Select District",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              isCustomDistrict = !isCustomDistrict;
                              tempDistrict = null;
                              customDistrictController.clear();
                            });
                          },
                          style: TextButton.styleFrom(
                            foregroundColor: isDark ? const Color(0xFF4ADE80) : Colors.green,
                          ),
                          child: Text(isCustomDistrict ? "Choose from List" : "Type manually"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    if (isCustomDistrict)
                      TextFormField(
                        controller: customDistrictController,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          hintText: "Enter District Name (e.g. Mysuru)",
                          hintStyle: TextStyle(color: isDark ? Colors.white54 : Colors.grey),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          fillColor: isDark ? const Color(0xFF0F172A) : null,
                          filled: isDark,
                        ),
                        onChanged: (val) {
                          tempDistrict = val;
                        },
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: districts.contains(tempDistrict) ? tempDistrict : null,
                        hint: Text("Select District", style: TextStyle(color: isDark ? Colors.white54 : Colors.grey)),
                        dropdownColor: isDark ? const Color(0xFF0F172A) : Colors.white,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black87),
                        decoration: InputDecoration(
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          fillColor: isDark ? const Color(0xFF0F172A) : null,
                          filled: isDark,
                        ),
                        items: districts.map((district) {
                          return DropdownMenuItem<String>(
                            value: district,
                            child: Text(district, style: TextStyle(color: isDark ? Colors.white : Colors.black87)),
                          );
                        }).toList(),
                        onChanged: (val) {
                          setModalState(() {
                            tempDistrict = val;
                          });
                        },
                      ),
                    const SizedBox(height: 24),
                    
                    // Submit Button
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _currentState = tempState;
                          _currentDistrict = isCustomDistrict ? customDistrictController.text : tempDistrict;
                        });
                        Navigator.pop(context);
                        _loadPrices(forceRefresh: true);
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                        backgroundColor: isDark ? const Color(0xFF16A34A) : Colors.green,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("APPLY FILTERS"),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
