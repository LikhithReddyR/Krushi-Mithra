import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:smart_farm/services/auth_service.dart';

class LocateFarmScreen extends StatefulWidget {
  const LocateFarmScreen({super.key});

  @override
  State<LocateFarmScreen> createState() => _LocateFarmScreenState();
}

class _LocateFarmScreenState extends State<LocateFarmScreen> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();

  List<LatLng> _polygonPoints = [];
  bool _isSatellite = true;
  double _areaSqMeters = 0.0;
  Position? _currentPosition;
  bool _isLoadingLocation = true;
  bool _isSearching = false;
  bool _isSaving = false;
  bool _isFetchingFarm = true;

  // Safe map lifecycle state
  bool _isMapReady = false;
  LatLng? _pendingMoveTarget;
  double? _pendingMoveZoom;

  static const String _prefKeyFarmPoints = 'cached_farm_polygon_points';
  static const String _prefKeyFarmArea = 'cached_farm_polygon_area';

  @override
  void initState() {
    super.initState();
    _loadCachedFarm();
    _getCurrentLocation(showMessage: false);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _safeMove(LatLng target, double zoom) {
    if (_isMapReady) {
      try {
        _mapController.move(target, zoom);
      } catch (e) {
        debugPrint('MapController move caught: $e');
      }
    } else {
      _pendingMoveTarget = target;
      _pendingMoveZoom = zoom;
    }
  }

  /// 1. Instant local cache load + background Firestore sync
  Future<void> _loadCachedFarm() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedJson = prefs.getString(_prefKeyFarmPoints);
      final cachedArea = prefs.getDouble(_prefKeyFarmArea);

      if (cachedJson != null && cachedJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(cachedJson);
        final cachedPoints = decoded.map((e) => LatLng((e['lat'] as num).toDouble(), (e['lng'] as num).toDouble())).toList();
        if (mounted) {
          setState(() {
            _polygonPoints = cachedPoints;
            _areaSqMeters = cachedArea ?? 0.0;
            _isFetchingFarm = false;
          });
          if (cachedPoints.isNotEmpty) {
            _safeMove(cachedPoints.first, 16.5);
          }
        }
      }
    } catch (_) {}

    // Cloud sync in background
    _syncFarmFromCloud();
  }

  Future<void> _syncFarmFromCloud() async {
    try {
      final uid = await _getActiveUserId();
      if (uid == null || uid.isEmpty) {
        if (mounted) setState(() => _isFetchingFarm = false);
        return;
      }

      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists && doc.data()?['farmLocation'] != null) {
        final List<dynamic> locs = doc.data()!['farmLocation'];
        final cloudPoints = locs.map((e) => LatLng((e['lat'] as num).toDouble(), (e['lng'] as num).toDouble())).toList();
        final cloudArea = (doc.data()?['farmAreaSqMeters'] as num?)?.toDouble() ?? 0.0;

        if (cloudPoints.isNotEmpty && mounted) {
          setState(() {
            _polygonPoints = cloudPoints;
            _areaSqMeters = cloudArea > 0 ? cloudArea : _SphericalUtil.computeArea(cloudPoints);
            _isFetchingFarm = false;
          });
          _safeMove(cloudPoints.first, 16.5);

          // Save to local cache
          final prefs = await SharedPreferences.getInstance();
          final encoded = jsonEncode(cloudPoints.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList());
          await prefs.setString(_prefKeyFarmPoints, encoded);
          await prefs.setDouble(_prefKeyFarmArea, _areaSqMeters);
        }
      }
    } catch (e) {
      debugPrint('Sync farm error: $e');
    } finally {
      if (mounted) setState(() => _isFetchingFarm = false);
    }
  }

  Future<String?> _getActiveUserId() async {
    String? uid = await AuthService.getUserId();
    if (uid != null && uid.isNotEmpty) return uid;

    final fbUser = FirebaseAuth.instance.currentUser;
    if (fbUser != null && fbUser.uid.isNotEmpty) return fbUser.uid;

    final prefs = await SharedPreferences.getInstance();
    final localUid = prefs.getString('auth_user_id') ?? prefs.getString('auth_user_phone');
    if (localUid != null && localUid.isNotEmpty) return localUid;

    return null;
  }

  /// 2. Robust Multi-Tier Location Retrieval
  Future<void> _getCurrentLocation({bool showMessage = true}) async {
    setState(() => _isLoadingLocation = true);

    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        if (showMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Please enable GPS / Location services on your phone.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      return;
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          setState(() => _isLoadingLocation = false);
          if (showMessage) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Location permission denied.'),
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        setState(() => _isLoadingLocation = false);
        if (showMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location permissions are permanently denied. Please allow location in App Settings.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
      return;
    }

    // Step A: Immediately apply last known position if available
    try {
      final lastKnown = await Geolocator.getLastKnownPosition();
      if (lastKnown != null && mounted) {
        setState(() {
          _currentPosition = lastKnown;
          _isLoadingLocation = false;
        });
        _safeMove(LatLng(lastKnown.latitude, lastKnown.longitude), 16.5);
      }
    } catch (_) {}

    // Step B: Query accurate GPS position
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 12),
        ),
      );
      if (mounted) {
        setState(() {
          _currentPosition = pos;
          _isLoadingLocation = false;
        });
        _safeMove(LatLng(pos.latitude, pos.longitude), 16.8);
        if (showMessage) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Located! ${pos.latitude.toStringAsFixed(4)}° N, ${pos.longitude.toStringAsFixed(4)}° E'),
              backgroundColor: const Color(0xFF166534),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      // Step C: Fallback to low-accuracy network fix
      try {
        final lowPos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.low,
            timeLimit: Duration(seconds: 6),
          ),
        );
        if (mounted) {
          setState(() {
            _currentPosition = lowPos;
            _isLoadingLocation = false;
          });
          _safeMove(LatLng(lowPos.latitude, lowPos.longitude), 15.5);
        }
      } catch (_) {
        if (mounted) setState(() => _isLoadingLocation = false);
      }
    }
  }

  /// 3. Resilient Dual-Engine Geocoding Search (Native + OpenStreetMap Nominatim for Kannada/Village support)
  Future<void> _searchLocation(String query) async {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) return;

    FocusScope.of(context).unfocus();
    setState(() => _isSearching = true);

    LatLng? foundLocation;
    String locationName = cleanQuery;

    // Engine 1: Android Native Geocoding
    try {
      final results = await locationFromAddress(cleanQuery);
      if (results.isNotEmpty) {
        foundLocation = LatLng(results.first.latitude, results.first.longitude);
      }
    } catch (_) {
      // Native geocoding often fails on Indian regional names or network issues
    }

    // Engine 2: OpenStreetMap Nominatim Fallback (excellent for Kannada, villages, taluks)
    if (foundLocation == null) {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(cleanQuery)}&format=json&limit=1&countrycodes=in',
        );
        final response = await http.get(uri, headers: {
          'User-Agent': 'KrushiMithraApp/1.0 (contact@krushimithra.com)',
          'Accept': 'application/json',
        }).timeout(const Duration(seconds: 8));

        if (response.statusCode == 200) {
          final data = jsonDecode(response.body) as List;
          if (data.isNotEmpty) {
            final lat = double.tryParse(data[0]['lat'].toString());
            final lon = double.tryParse(data[0]['lon'].toString());
            if (lat != null && lon != null) {
              foundLocation = LatLng(lat, lon);
              locationName = data[0]['display_name']?.toString().split(',').first ?? locationName;
            }
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() => _isSearching = false);
      if (foundLocation != null) {
        _safeMove(foundLocation, 15.5);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Moved to $locationName'),
            backgroundColor: const Color(0xFF166534),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location not found. Try searching village, town, or district (e.g. Chintamani, Kolar, Mandya).'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _handleTap(TapPosition tapPosition, LatLng latlng) {
    setState(() {
      _polygonPoints.add(latlng);
      _calculateArea();
    });
  }

  void _calculateArea() {
    if (_polygonPoints.length < 3) {
      _areaSqMeters = 0.0;
      return;
    }
    _areaSqMeters = _SphericalUtil.computeArea(_polygonPoints);
  }

  void _undoLastPoint() {
    if (_polygonPoints.isNotEmpty) {
      setState(() {
        _polygonPoints.removeLast();
        _calculateArea();
      });
    }
  }

  void _clearMap() {
    setState(() {
      _polygonPoints.clear();
      _areaSqMeters = 0.0;
    });
  }

  Future<void> _saveLocation() async {
    if (_polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please mark at least 3 corner points to form your farm boundary.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final uid = await _getActiveUserId();
    if (!mounted) return;
    if (uid == null || uid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in to save your farm boundary.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final farmData = _polygonPoints.map((p) => {'lat': p.latitude, 'lng': p.longitude}).toList();
      final totalAcres = _areaSqMeters * 0.000247105;
      final farmSizeStr = '${totalAcres.toStringAsFixed(1)} Acres';

      // 1. Save locally for instant offline retrieval
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyFarmPoints, jsonEncode(farmData));
      await prefs.setDouble(_prefKeyFarmArea, _areaSqMeters);

      // 2. Save to cloud Firestore
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'farmLocation': farmData,
        'farmAreaSqMeters': _areaSqMeters,
        'farmSize': farmSizeStr,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Farm saved! Area: $farmSizeStr'),
            backgroundColor: const Color(0xFF166534),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved locally! Cloud backup failed: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final totalAcres = _areaSqMeters * 0.000247105;
    final fullAcres = totalAcres.floor();
    final remainingGuntas = ((totalAcres - fullAcres) * 40).round();

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Locate My Farm',
          style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        elevation: 0,
        actions: [
          if (_polygonPoints.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.undo_rounded),
              tooltip: 'Undo last point',
              onPressed: _undoLastPoint,
            ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Clear boundary',
            onPressed: _clearMap,
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. FlutterMap with safe ready callback & scale-protected tiles
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _polygonPoints.isNotEmpty
                  ? _polygonPoints.first
                  : (_currentPosition != null
                      ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
                      : const LatLng(13.1600, 78.0500)), // Default Chintamani / Karnataka region
              initialZoom: _polygonPoints.isNotEmpty || _currentPosition != null ? 16.5 : 9.0,
              maxZoom: 20.0,
              minZoom: 4.0,
              onMapReady: () {
                _isMapReady = true;
                if (_pendingMoveTarget != null) {
                  _mapController.move(_pendingMoveTarget!, _pendingMoveZoom ?? 16.5);
                  _pendingMoveTarget = null;
                  _pendingMoveZoom = null;
                }
              },
              onTap: _handleTap,
            ),
            children: [
              TileLayer(
                urlTemplate: _isSatellite
                    ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                    : (isDark
                        ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
                        : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
                subdomains: const ['a', 'b', 'c', 'd'],
                maxNativeZoom: _isSatellite ? 18 : 19,
                maxZoom: 20,
                userAgentPackageName: 'com.example.smart_farm',
              ),

              // Farm boundary polygon
              if (_polygonPoints.isNotEmpty)
                PolygonLayer(
                  polygons: [
                    Polygon(
                      points: _polygonPoints,
                      color: const Color(0xFF22C55E).withValues(alpha: 0.28),
                      borderColor: const Color(0xFF16A34A),
                      borderStrokeWidth: 2.8,
                      isFilled: true,
                    ),
                  ],
                ),

              // Vertex markers & User GPS Marker
              MarkerLayer(
                markers: [
                  // Numbered corner boundary pins
                  ..._polygonPoints.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final pt = entry.value;
                    return Marker(
                      point: pt,
                      width: 26,
                      height: 26,
                      child: Container(
                        decoration: BoxDecoration(
                          color: const Color(0xFF15803D),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            '${idx + 1}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),

                  // User current location marker
                  if (_currentPosition != null)
                    Marker(
                      point: LatLng(_currentPosition!.latitude, _currentPosition!.longitude),
                      width: 26,
                      height: 26,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.blue.shade600,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 3),
                          boxShadow: const [
                            BoxShadow(color: Colors.black38, blurRadius: 6, offset: Offset(0, 2)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // 2. Search Bar Overlay (Top Left & Center)
          Positioned(
            top: 14,
            left: 14,
            right: 80,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1E293B) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    onSubmitted: _searchLocation,
                    style: TextStyle(
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                      fontSize: 13.5,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search village, town, taluk...',
                      hintStyle: TextStyle(
                        fontSize: 13,
                        color: isDark ? Colors.white54 : Colors.grey.shade500,
                      ),
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF16A34A), size: 20),
                      suffixIcon: _isSearching
                          ? const Padding(
                              padding: EdgeInsets.all(12.0),
                              child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                            )
                          : (_searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(Icons.close_rounded, size: 18),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                if (_isLoadingLocation || _isFetchingFarm) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF166534),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 12,
                          height: 12,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _isLoadingLocation ? 'Locating GPS...' : 'Loading saved farm...',
                          style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // 3. Right Floating Map Controls (GPS + Layer Switcher)
          Positioned(
            top: 14,
            right: 14,
            child: Column(
              children: [
                // GPS Center Button
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () {
                      if (_currentPosition != null) {
                        _safeMove(LatLng(_currentPosition!.latitude, _currentPosition!.longitude), 17.0);
                      } else {
                        _getCurrentLocation(showMessage: true);
                      }
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(Icons.my_location_rounded, color: Color(0xFF16A34A), size: 22),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Satellite / Map toggle
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _isSatellite = !_isSatellite),
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _isSatellite ? const Color(0xFF16A34A) : Colors.transparent,
                          width: 1.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        _isSatellite ? Icons.satellite_alt_rounded : Icons.map_rounded,
                        color: _isSatellite ? const Color(0xFF16A34A) : Colors.grey.shade700,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 4. Bottom Measuring & Save Control Sheet
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F172A) : Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
                  width: 1,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Area Display Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF14532D), Color(0xFF166534)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF166534).withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Farm Area',
                                    style: TextStyle(
                                      color: Colors.white70,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _polygonPoints.length < 3
                                        ? '0.0 Acres'
                                        : (fullAcres > 0
                                            ? '$fullAcres Acres $remainingGuntas Guntas'
                                            : '${totalAcres.toStringAsFixed(2)} Acres ($remainingGuntas Guntas)'),
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  '${_polygonPoints.length} points',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_polygonPoints.length >= 3) ...[
                            const SizedBox(height: 6),
                            const Divider(color: Colors.white24, height: 1),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${(_areaSqMeters / 10000).toStringAsFixed(2)} Hectares',
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                ),
                                Text(
                                  '${_areaSqMeters.toStringAsFixed(0)} Sq. Meters',
                                  style: const TextStyle(fontSize: 11, color: Colors.white70),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    // Instruction / Boundary prompt
                    if (_polygonPoints.length < 3)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            const Icon(Icons.touch_app_rounded, size: 16, color: Color(0xFF16A34A)),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                _polygonPoints.isEmpty
                                    ? 'Tap map to mark the first corner of your farm.'
                                    : 'Mark ${3 - _polygonPoints.length} more corner point(s) to enclose farm.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Action Buttons Row
                    Row(
                      children: [
                        if (_polygonPoints.isNotEmpty) ...[
                          Expanded(
                            flex: 2,
                            child: OutlinedButton.icon(
                              onPressed: _undoLastPoint,
                              icon: const Icon(Icons.undo_rounded, size: 16),
                              label: const Text('Undo', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: isDark ? Colors.white70 : const Color(0xFF334155),
                                side: BorderSide(color: isDark ? Colors.white24 : const Color(0xFFCBD5E1)),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          flex: 3,
                          child: ElevatedButton.icon(
                            onPressed: _saveLocation,
                            icon: _isSaving
                                ? const SizedBox.shrink()
                                : const Icon(Icons.check_circle_rounded, size: 17),
                            label: _isSaving
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                                  )
                                : const Text('Save Farm', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.bold)),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF166534),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              elevation: 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Utility for spherical polygon area calculation
class _SphericalUtil {
  static double computeArea(List<LatLng> path) {
    return computeSignedArea(path).abs();
  }

  static double computeSignedArea(List<LatLng> path) {
    if (path.length < 3) return 0.0;
    double total = 0.0;
    final int size = path.length;
    final LatLng prev = path[size - 1];
    double prevTanLat = math.tan((math.pi / 2 - _radians(prev.latitude)) / 2);
    double prevLng = _radians(prev.longitude);

    for (int i = 0; i < size; i++) {
      final LatLng point = path[i];
      final double tanLat = math.tan((math.pi / 2 - _radians(point.latitude)) / 2);
      final double lng = _radians(point.longitude);
      total += _polarTriangleArea(tanLat, lng, prevTanLat, prevLng);
      prevTanLat = tanLat;
      prevLng = lng;
    }
    return total * (6371009.0 * 6371009.0);
  }

  static double _polarTriangleArea(double tan1, double lng1, double tan2, double lng2) {
    final double deltaLng = lng1 - lng2;
    final double t = tan1 * tan2;
    return 2 * math.atan2(t * math.sin(deltaLng), 1 + t * math.cos(deltaLng));
  }

  static double _radians(double degree) => degree * math.pi / 180.0;
}
