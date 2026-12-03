import 'dart:io';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_farm/widgets/farm_loader.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/services/auth_service.dart';

class ScanHistoryScreen extends StatefulWidget {
  const ScanHistoryScreen({super.key});

  @override
  State<ScanHistoryScreen> createState() => _ScanHistoryScreenState();
}

class _ScanHistoryScreenState extends State<ScanHistoryScreen> {
  String _activeUid = '';
  bool _isLoading = true;
  List<Map<String, dynamic>> _localScans = [];

  @override
  void initState() {
    super.initState();
    _loadUserAndScans();
  }

  Future<void> _loadUserAndScans() async {
    // 1. Get user ID
    String uid = (await AuthService.getUserId()) ?? '';
    if (uid.isEmpty) {
      uid = FirebaseAuth.instance.currentUser?.uid ?? '';
    }
    if (uid.isEmpty) {
      final email = await AuthService.getUserEmail();
      if (email != null && email.isNotEmpty) {
        try {
          final query = await FirebaseFirestore.instance
              .collection('users')
              .where('email', isEqualTo: email.trim())
              .limit(1)
              .get();
          if (query.docs.isNotEmpty) {
            uid = query.docs.first.id;
          }
        } catch (_) {}
      }
    }

    // 2. Load locally cached scans
    List<Map<String, dynamic>> local = [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawList = prefs.getStringList('local_scans_cache') ?? [];
      for (final raw in rawList) {
        try {
          final decoded = json.decode(raw) as Map<String, dynamic>;
          local.add(decoded);
        } catch (_) {}
      }
    } catch (_) {}

    if (mounted) {
      setState(() {
        _activeUid = uid;
        _localScans = local;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? Theme.of(context).primaryColor : const Color(0xFF8B9467);

    if (_isLoading) {
      return Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(
            TranslationService.translate('scan_history'),
            style: TextStyle(
              color: Theme.of(context).textTheme.titleLarge?.color,
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
          elevation: 0,
        ),
        body: Center(child: FarmLoader(size: 60, color: accentColor)),
      );
    }

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          TranslationService.translate('scan_history'),
          style: TextStyle(
            color: Theme.of(context).textTheme.titleLarge?.color,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        elevation: 0,
        iconTheme: IconThemeData(color: accentColor),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh scans',
            onPressed: _loadUserAndScans,
          ),
        ],
      ),
      body: _activeUid.isEmpty && _localScans.isEmpty
          ? Center(
              child: Text(
                TranslationService.translate('no_scans_yet'),
                style: TextStyle(
                  color: isDark ? Colors.white60 : const Color(0xFF9E9E9E),
                  fontSize: 16,
                ),
              ),
            )
          : _activeUid.isNotEmpty
              ? StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(_activeUid)
                      .collection('scans')
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting && _localScans.isEmpty) {
                      return Center(child: FarmLoader(size: 60, color: accentColor));
                    }

                    // Collect all scans from Firestore
                    final List<Map<String, dynamic>> combined = [];
                    final Set<String> seenIds = {};

                    if (snapshot.hasData && snapshot.data != null) {
                      for (final doc in snapshot.data!.docs) {
                        final data = doc.data() as Map<String, dynamic>;
                        final docId = data['id']?.toString() ?? doc.id;
                        seenIds.add(docId);
                        combined.add(data);
                      }
                    }

                    // Add local cached scans that haven't been synced or seen yet
                    for (final l in _localScans) {
                      final lid = l['id']?.toString() ?? '';
                      if (lid.isNotEmpty && !seenIds.contains(lid)) {
                        combined.add(l);
                        seenIds.add(lid);
                      }
                    }

                    if (combined.isEmpty) {
                      return Center(
                        child: Text(
                          TranslationService.translate('no_scans_yet'),
                          style: TextStyle(
                            color: isDark ? Colors.white60 : const Color(0xFF9E9E9E),
                            fontSize: 16,
                          ),
                        ),
                      );
                    }

                    return _buildScansList(combined, isDark, accentColor);
                  },
                )
              : _buildScansList(_localScans, isDark, accentColor),
    );
  }

  Widget _buildScansList(List<Map<String, dynamic>> scans, bool isDark, Color accentColor) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: scans.length,
      itemBuilder: (context, index) {
        final data = scans[index];
        final type = data['type'] ?? 'leaf_scan';
        final imagePath = data['imagePath'];
        final dynamic rawTimestamp = data['timestamp'];

        String dateStr = 'Recent';
        if (rawTimestamp is Timestamp) {
          dateStr = rawTimestamp.toDate().toLocal().toString().split('.')[0];
        } else if (rawTimestamp is String) {
          try {
            dateStr = DateTime.parse(rawTimestamp).toLocal().toString().split('.')[0];
          } catch (_) {
            dateStr = rawTimestamp;
          }
        }

        return Card(
          color: Theme.of(context).cardColor,
          elevation: 2,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          type == 'soil_moisture' ? Icons.grass : Icons.eco,
                          color: accentColor,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          type == 'soil_moisture' ? 'Soil Moisture' : 'Leaf Analysis',
                          style: TextStyle(
                            color: accentColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      dateStr,
                      style: TextStyle(
                        color: isDark ? Colors.white60 : const Color(0xFF757575),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (imagePath != null && File(imagePath).existsSync())
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(imagePath),
                      height: 150,
                      width: double.infinity,
                      fit: BoxFit.cover,
                    ),
                  ),
                if (imagePath != null && File(imagePath).existsSync())
                  const SizedBox(height: 12),

                if (type == 'soil_moisture') ...[
                  _buildInfoRow(context, Icons.thermostat, 'Temp', '${data['temperature']}°C'),
                  _buildInfoRow(context, Icons.water_drop, 'Humidity', '${data['humidity']}%'),
                  _buildInfoRow(context, Icons.cloudy_snowing, 'Rainfall', '${data['rainfall']}mm'),
                  const Divider(height: 20),
                  Text(
                    'Result: ${data['predictedLabel'] ?? 'Unknown'} (${data['predictedPercent'] != null ? (data['predictedPercent'] as num).toStringAsFixed(0) : '0'}%)',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    data['aiInsight'] ?? data['recommendation'] ?? '',
                    style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87),
                  ),
                ] else ...[
                  if (data['cropName'] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6.0),
                      child: Text(
                        '${data['cropName']} • ${data['condition'] ?? 'Diagnosis'}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ),
                  Text(
                    data['result'] ?? 'No result',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoRow(BuildContext context, IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.grey),
          const SizedBox(width: 4),
          Text('$label: ', style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
