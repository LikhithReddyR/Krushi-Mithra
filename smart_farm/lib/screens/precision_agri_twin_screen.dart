import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math' as math;
import 'package:smart_farm/services/translation_service.dart';

class PrecisionAgriTwinScreen extends StatefulWidget {
  const PrecisionAgriTwinScreen({super.key});

  @override
  State<PrecisionAgriTwinScreen> createState() => _PrecisionAgriTwinScreenState();
}

class _PrecisionAgriTwinScreenState extends State<PrecisionAgriTwinScreen>
    with SingleTickerProviderStateMixin {
  final MapController _mapController = MapController();
  
  List<LatLng> _farmBoundary = [];
  bool _isLoading = true;
  bool _isSatellite = true;
  int _selectedLayerIndex = 0; // 0: NDVI, 1: Moisture, 2: Elevation, 3: Pest Drone
  int _timeStepIndex = 3; // 0: -30d, 1: -15d, 2: -7d, 3: Today
  
  // AR & Field Notes
  bool _showFieldNotes = false;
  final List<Map<String, dynamic>> _fieldNotes = [
    {
      'title': 'Organic Neem Spray',
      'desc': 'Applied 5L foliar spray across East boundary.',
      'date': 'July 18, 2026',
      'latOffset': 0.0003,
      'lngOffset': 0.0003,
      'icon': Icons.eco,
      'color': Colors.green,
    },
    {
      'title': 'Soil Sensor Probe #2',
      'desc': 'NPK reading: N: 42mg/kg, P: 18mg/kg, K: 180mg/kg.',
      'date': 'July 20, 2026',
      'latOffset': -0.0003,
      'lngOffset': -0.0002,
      'icon': Icons.sensors,
      'color': Colors.blue,
    },
    {
      'title': 'Pest Hotspot Check',
      'desc': 'Minor aphid presence detected. Ladybug biocontrol released.',
      'date': 'July 21, 2026',
      'latOffset': 0.0002,
      'lngOffset': -0.0004,
      'icon': Icons.bug_report,
      'color': Colors.orange,
    },
  ];

  // Selected Sector Details
  int? _selectedSector;

  final List<String> _layerTitles = [
    'NDVI (Crop Vigor)',
    'Soil Moisture',
    'Elevation & Drainage',
    'Drone Pest Sweep',
  ];

  final List<IconData> _layerIcons = [
    Icons.satellite_alt,
    Icons.water_drop,
    Icons.landscape,
    Icons.flight_takeoff,
  ];

  final List<List<Map<String, dynamic>>> _historicalSectorData = [
    // -30 Days
    [
      {'name': 'Sector A (North)', 'score': 0.52, 'status': 'Emerging Vigor', 'moisture': 34, 'advice': 'Initial shoot development. Maintain baseline watering.'},
      {'name': 'Sector B (Center)', 'score': 0.44, 'status': 'Low Chlorophyll', 'moisture': 22, 'advice': 'Early nitrogen boost recommended with compost tea.'},
      {'name': 'Sector C (South)', 'score': 0.58, 'status': 'Optimal Sprouting', 'moisture': 39, 'advice': 'Soil aeration is ideal. Continue drip schedule.'},
    ],
    // -15 Days
    [
      {'name': 'Sector A (North)', 'score': 0.68, 'status': 'Healthy Growth', 'moisture': 38, 'advice': 'Canopy spreading well. No immediate action.'},
      {'name': 'Sector B (Center)', 'score': 0.51, 'status': 'Water Stress Alert', 'moisture': 19, 'advice': 'Root zone moisture dropping fast. Increase irrigation by 25%.'},
      {'name': 'Sector C (South)', 'score': 0.74, 'status': 'Vibrant Canopy', 'moisture': 41, 'advice': 'Excellent photosynthesis rate. Prepare for flowering phase.'},
    ],
    // -7 Days
    [
      {'name': 'Sector A (North)', 'score': 0.79, 'status': 'High Chlorophyll', 'moisture': 40, 'advice': 'Lush foliage. Monitor leaf margins for fungal spots.'},
      {'name': 'Sector B (Center)', 'score': 0.57, 'status': 'Recovering', 'moisture': 26, 'advice': 'Irrigation adjustment working. Continue organic foliar feed.'},
      {'name': 'Sector C (South)', 'score': 0.85, 'status': 'Peak Vigor', 'moisture': 44, 'advice': 'Flowering initiated. Ensure potassium balance.'},
    ],
    // Today (Live Orbit)
    [
      {'name': 'Sector A (North)', 'score': 0.88, 'status': 'Excellent (0.88 NDVI)', 'moisture': 42, 'advice': 'Optimal photosynthesis index. Ready for fruiting/grain set.'},
      {'name': 'Sector B (Center)', 'score': 0.65, 'status': 'Moderate Stress (0.65)', 'moisture': 21, 'advice': 'Dry spot detected in center-east depression. Apply 200L/acre targeted drip.'},
      {'name': 'Sector C (South)', 'score': 0.92, 'status': 'Lush Peak (0.92 NDVI)', 'moisture': 45, 'advice': 'High yield potential verified by Sentinel-2 L2A pass.'},
    ],
  ];

  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _loadOrSimulateBoundary();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadOrSimulateBoundary() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    List<LatLng> loadedPoints = [];

    if (uid != null) {
      try {
        final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        if (doc.exists && doc.data()!['farmLocation'] != null) {
          final List<dynamic> locs = doc.data()!['farmLocation'];
          loadedPoints = locs.map((e) => LatLng(e['lat'] as double, e['lng'] as double)).toList();
        }
      } catch (e) {
        debugPrint('Error loading farm for Digital Twin: $e');
      }
    }

    if (loadedPoints.isEmpty || loadedPoints.length < 3) {
      // Simulate realistic farm polygon around Mandya / Agricultural hub
      const centerLat = 12.5218;
      const centerLng = 76.8951;
      loadedPoints = [
        const LatLng(centerLat + 0.0018, centerLng - 0.0015),
        const LatLng(centerLat + 0.0020, centerLng + 0.0016),
        const LatLng(centerLat - 0.0014, centerLng + 0.0018),
        const LatLng(centerLat - 0.0016, centerLng - 0.0014),
      ];
    }

    if (mounted) {
      setState(() {
        _farmBoundary = loadedPoints;
        _isLoading = false;
        _selectedSector = 1; // Default select Sector B
      });
      if (_farmBoundary.isNotEmpty) {
        Future.delayed(const Duration(milliseconds: 300), () {
          _mapController.move(_farmBoundary.first, 16.5);
        });
      }
    }
  }

  LatLng _getSectorCenter(int sectorIndex) {
    if (_farmBoundary.isEmpty) return const LatLng(12.5218, 76.8951);
    double avgLat = 0;
    double avgLng = 0;
    for (var p in _farmBoundary) {
      avgLat += p.latitude;
      avgLng += p.longitude;
    }
    avgLat /= _farmBoundary.length;
    avgLng /= _farmBoundary.length;

    if (sectorIndex == 0) return LatLng(avgLat + 0.0006, avgLng);
    if (sectorIndex == 1) return LatLng(avgLat, avgLng);
    return LatLng(avgLat - 0.0006, avgLng);
  }

  List<Polygon> _buildSectorPolygons() {
    if (_farmBoundary.length < 3) return [];

    // Split boundary into 3 sectors visually
    final center = _getSectorCenter(1);
    final sectorColors = _getSectorColorsForCurrentLayer();

    return [
      // Sector A (North half approximation)
      Polygon(
        points: _farmBoundary.map((p) {
          return p.latitude > center.latitude ? p : LatLng(center.latitude, p.longitude);
        }).toList(),
        color: sectorColors[0].withOpacity(0.55),
        borderColor: _selectedSector == 0 ? Colors.white : sectorColors[0],
        borderStrokeWidth: _selectedSector == 0 ? 3.5 : 2.0,
      ),
      // Sector B (Center band approximation)
      Polygon(
        points: _farmBoundary.map((p) {
          final latDiff = (p.latitude - center.latitude).abs();
          return latDiff < 0.0008 ? p : LatLng(center.latitude + (p.latitude > center.latitude ? 0.0004 : -0.0004), p.longitude);
        }).toList(),
        color: sectorColors[1].withOpacity(0.55),
        borderColor: _selectedSector == 1 ? Colors.white : sectorColors[1],
        borderStrokeWidth: _selectedSector == 1 ? 3.5 : 2.0,
      ),
      // Sector C (South half approximation)
      Polygon(
        points: _farmBoundary.map((p) {
          return p.latitude <= center.latitude ? p : LatLng(center.latitude, p.longitude);
        }).toList(),
        color: sectorColors[2].withOpacity(0.55),
        borderColor: _selectedSector == 2 ? Colors.white : sectorColors[2],
        borderStrokeWidth: _selectedSector == 2 ? 3.5 : 2.0,
      ),
    ];
  }

  List<Color> _getSectorColorsForCurrentLayer() {
    final currentData = _historicalSectorData[_timeStepIndex];
    if (_selectedLayerIndex == 0) {
      // NDVI: Score determines color
      return currentData.map((d) {
        final score = d['score'] as double;
        if (score >= 0.8) return const Color(0xFF1B5E20); // Deep lush green
        if (score >= 0.68) return const Color(0xFF4CAF50); // Healthy green
        if (score >= 0.55) return const Color(0xFFFFB300); // Amber warning
        return const Color(0xFFE53935); // Red alert
      }).toList();
    } else if (_selectedLayerIndex == 1) {
      // Soil Moisture
      return currentData.map((d) {
        final moist = d['moisture'] as int;
        if (moist >= 40) return const Color(0xFF0D47A1); // Deep saturated blue
        if (moist >= 30) return const Color(0xFF2196F3); // Optimal blue
        return const Color(0xFFFF7043); // Dry orange
      }).toList();
    } else if (_selectedLayerIndex == 2) {
      // Topography Elevation
      return [
        const Color(0xFF8D6E63), // High ridge brown
        const Color(0xFFA1887F), // Mid slope
        const Color(0xFF4DB6AC), // Low basin run-off
      ];
    } else {
      // Pest Drone Sweep
      return [
        const Color(0xFF81C784), // Low risk green
        const Color(0xFFFF8A65), // Moderate Aphid vector
        const Color(0xFF66BB6A), // Safe
      ];
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primary = Theme.of(context).primaryColor;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF0F1E16) : const Color(0xFFF1F8F4),
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.satellite_alt, color: Colors.greenAccent, size: 20),
            ),
            const SizedBox(width: 10),
            const Text(
              'Precision Agri-Twin™',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_isSatellite ? Icons.map_outlined : Icons.satellite),
            tooltip: 'Toggle Base Map',
            onPressed: () => setState(() => _isSatellite = !_isSatellite),
          ),
          IconButton(
            icon: Icon(_showFieldNotes ? Icons.pin_drop : Icons.pin_drop_outlined,
                color: _showFieldNotes ? Colors.amberAccent : null),
            tooltip: 'Toggle AR Field Notes',
            onPressed: () {
              setState(() => _showFieldNotes = !_showFieldNotes);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(_showFieldNotes
                      ? '📍 AR Field Notes & Pins Enabled over live map coordinates.'
                      : '📍 Field Notes hidden.'),
                  duration: const Duration(seconds: 2),
                ),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                // Map Background
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _farmBoundary.isNotEmpty
                        ? _farmBoundary.first
                        : const LatLng(12.5218, 76.8951),
                    initialZoom: 16.5,
                    onTap: (_, __) => setState(() => _selectedSector = null),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: _isSatellite
                          ? 'https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'
                          : 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.smartfarm.krushimithra',
                    ),
                    // Heatmap Sector Polygons
                    PolygonLayer(polygons: _buildSectorPolygons()),
                    // Sector Markers / Pins
                    MarkerLayer(
                      markers: [
                        for (int i = 0; i < 3; i++)
                          Marker(
                            point: _getSectorCenter(i),
                            width: 110,
                            height: 48,
                            child: GestureDetector(
                              onTap: () => setState(() => _selectedSector = i),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: _selectedSector == i
                                      ? Colors.white
                                      : Colors.black.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: _selectedSector == i ? primary : Colors.white38,
                                    width: _selectedSector == i ? 2.5 : 1,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(color: Colors.black45, blurRadius: 6, offset: Offset(0, 3)),
                                  ],
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      'Sector ${['A', 'B', 'C'][i]}',
                                      style: TextStyle(
                                        color: _selectedSector == i ? Colors.black87 : Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                    Text(
                                      _selectedLayerIndex == 0
                                          ? 'NDVI: ${_historicalSectorData[_timeStepIndex][i]['score']}'
                                          : _selectedLayerIndex == 1
                                              ? '${_historicalSectorData[_timeStepIndex][i]['moisture']}% Moist'
                                              : _selectedLayerIndex == 2
                                                  ? '+8${30 + i * 4}m ASL'
                                                  : 'Drone Check',
                                      style: TextStyle(
                                        color: _selectedSector == i ? primary : Colors.greenAccent,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        // AR Field Notes Pins
                        if (_showFieldNotes && _farmBoundary.isNotEmpty)
                          for (var note in _fieldNotes)
                            Marker(
                              point: LatLng(
                                _farmBoundary.first.latitude + (note['latOffset'] as double),
                                _farmBoundary.first.longitude + (note['lngOffset'] as double),
                              ),
                              width: 44,
                              height: 44,
                              child: GestureDetector(
                                onTap: () => _showNoteDialog(note),
                                child: AnimatedBuilder(
                                  animation: _pulseController,
                                  builder: (context, child) {
                                    return Transform.scale(
                                      scale: 1.0 + (_pulseController.value * 0.15),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: note['color'] as Color,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: Colors.white, width: 2),
                                          boxShadow: const [
                                            BoxShadow(color: Colors.black54, blurRadius: 8),
                                          ],
                                        ),
                                        child: Icon(note['icon'] as IconData, color: Colors.white, size: 22),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                      ],
                    ),
                  ],
                ),

                // Top Layer Selection Bar
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Container(
                    height: 54,
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1E3A2B).withOpacity(0.92) : Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 12, offset: const Offset(0, 4)),
                      ],
                    ),
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: _layerTitles.length,
                      itemBuilder: (context, idx) {
                        final isSelected = _selectedLayerIndex == idx;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedLayerIndex = idx),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? primary : Colors.transparent,
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Row(
                              children: [
                                Icon(_layerIcons[idx],
                                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                                    size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  _layerTitles[idx].split(' ')[0],
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : (isDark ? Colors.white70 : Colors.black87),
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),

                // Satellite Pass Timeline Slider
                Positioned(
                  bottom: _selectedSector != null ? 240 : 20,
                  left: 16,
                  right: 16,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF1B3B28).withOpacity(0.94) : Colors.white.withOpacity(0.95),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 15, offset: const Offset(0, 6)),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                const Icon(Icons.history, color: Colors.amber, size: 18),
                                const SizedBox(width: 6),
                                Text(
                                  'Satellite Telemetry Orbit History',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: isDark ? Colors.white : Colors.black87,
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                ['30 Days Ago', '15 Days Ago', '7 Days Ago', 'Today (Live Orbit)'][_timeStepIndex],
                                style: TextStyle(color: primary, fontWeight: FontWeight.bold, fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: primary,
                            inactiveTrackColor: Colors.grey.withOpacity(0.3),
                            thumbColor: primary,
                            trackHeight: 6,
                          ),
                          child: Slider(
                            value: _timeStepIndex.toDouble(),
                            min: 0,
                            max: 3,
                            divisions: 3,
                            onChanged: (val) {
                              setState(() => _timeStepIndex = val.round());
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom Diagnostic Sheet for Selected Sector
                if (_selectedSector != null)
                  Positioned(
                    bottom: 0,
                    left: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF142F20) : Colors.white,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 20, offset: Offset(0, -6)),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: primary.withOpacity(0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(Icons.analytics, color: primary, size: 24),
                                  ),
                                  const SizedBox(width: 12),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _historicalSectorData[_timeStepIndex][_selectedSector!]['name'],
                                        style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Sentinel-2 L2A Multispectral Scan',
                                        style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () => setState(() => _selectedSector = null),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: _metricTile(
                                  'NDVI Health',
                                  '${_historicalSectorData[_timeStepIndex][_selectedSector!]['score']}',
                                  _historicalSectorData[_timeStepIndex][_selectedSector!]['status'],
                                  Icons.eco,
                                  isDark,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _metricTile(
                                  'Root Moisture',
                                  '${_historicalSectorData[_timeStepIndex][_selectedSector!]['moisture']}%',
                                  _historicalSectorData[_timeStepIndex][_selectedSector!]['moisture'] < 25
                                      ? 'Dry Alert'
                                      : 'Optimal Level',
                                  Icons.water_drop,
                                  isDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: primary.withOpacity(isDark ? 0.2 : 0.08),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: primary.withOpacity(0.3)),
                            ),
                            child: Row(
                              children: [
                                Icon(Icons.auto_awesome, color: primary, size: 22),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'AI Actionable Prescription',
                                        style: TextStyle(fontWeight: FontWeight.bold, color: primary, fontSize: 13),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        _historicalSectorData[_timeStepIndex][_selectedSector!]['advice'],
                                        style: TextStyle(fontSize: 12.5, height: 1.3, color: isDark ? Colors.white.withOpacity(0.9) : Colors.black87),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      '⚡ Triggered automated irrigation / task for Sector ${['A', 'B', 'C'][_selectedSector!]}!',
                                    ),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                              ),
                              icon: const Icon(Icons.bolt),
                              label: const Text('Execute AI Recommendation Action', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
    );
  }

  Widget _metricTile(String label, String val, String sub, IconData icon, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: Theme.of(context).primaryColor, size: 24),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(val, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                Text(sub, style: TextStyle(fontSize: 11, color: Colors.grey.shade600, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showNoteDialog(Map<String, dynamic> note) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Icon(note['icon'] as IconData, color: note['color'] as Color),
            const SizedBox(width: 10),
            Text(note['title'] as String, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(note['desc'] as String, style: const TextStyle(fontSize: 14, height: 1.4)),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.calendar_today, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text('Logged on: ${note['date']}', style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
