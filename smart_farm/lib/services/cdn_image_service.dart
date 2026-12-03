import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized CDN Image Service for Krushi Mithra
/// Fetches image URLs hosted on ImageKit from Firebase Firestore,
/// with local persistent cache and offline asset fallbacks.
class CdnImageService {
  static final CdnImageService instance = CdnImageService._internal();
  CdnImageService._internal();

  final Map<String, String> _cropImages = {};
  final Map<String, String> _generalImages = {};
  final Map<String, String> _machineryImages = {};
  bool _isInitialized = false;

  static const String _prefCropKey = 'krushi_cdn_crop_images';
  static const String _prefGeneralKey = 'krushi_cdn_general_images';
  static const String _prefMachineryKey = 'krushi_cdn_machinery_images';

  /// Initialize service on app start
  Future<void> initialize() async {
    if (_isInitialized) return;

    // 1. Instant load from local SharedPreferences cache
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedCrops = prefs.getString(_prefCropKey);
      if (cachedCrops != null) {
        final Map<String, dynamic> decoded = jsonDecode(cachedCrops);
        decoded.forEach((k, v) => _cropImages[k] = v.toString());
      }

      final cachedGeneral = prefs.getString(_prefGeneralKey);
      if (cachedGeneral != null) {
        final Map<String, dynamic> decoded = jsonDecode(cachedGeneral);
        decoded.forEach((k, v) => _generalImages[k] = v.toString());
      }

      final cachedMachinery = prefs.getString(_prefMachineryKey);
      if (cachedMachinery != null) {
        final Map<String, dynamic> decoded = jsonDecode(cachedMachinery);
        decoded.forEach((k, v) => _machineryImages[k] = v.toString());
      }
    } catch (e) {
      debugPrint('⚠️ CdnImageService: Failed reading local cache: $e');
    }

    _isInitialized = true;

    // 2. Fetch fresh mappings from Firebase Firestore in background
    _syncFromFirestore();
  }

  Future<void> _syncFromFirestore() async {
    try {
      final firestore = FirebaseFirestore.instance;

      // Crop images
      final cropDoc = await firestore.collection('app_assets').doc('crop_images').get();
      if (cropDoc.exists && cropDoc.data() != null) {
        final data = cropDoc.data()!;
        data.forEach((k, v) {
          if (!k.startsWith('_')) {
            _cropImages[k] = v.toString();
          }
        });

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefCropKey, jsonEncode(_cropImages));
      }

      // General images
      final genDoc = await firestore.collection('app_assets').doc('general_images').get();
      if (genDoc.exists && genDoc.data() != null) {
        final data = genDoc.data()!;
        data.forEach((k, v) {
          if (!k.startsWith('_')) {
            _generalImages[k] = v.toString();
          }
        });

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefGeneralKey, jsonEncode(_generalImages));
      }

      // Machinery images
      final machDoc = await firestore.collection('app_assets').doc('machinery_images').get();
      if (machDoc.exists && machDoc.data() != null) {
        final data = machDoc.data()!;
        data.forEach((k, v) {
          if (!k.startsWith('_')) {
            _machineryImages[k] = v.toString();
          }
        });

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_prefMachineryKey, jsonEncode(_machineryImages));
      }

      debugPrint('✅ CdnImageService: Synced ${_cropImages.length} crops, ${_generalImages.length} general, ${_machineryImages.length} machinery from Firestore');
    } catch (e) {
      debugPrint('⚠️ CdnImageService: Firestore sync failed (will use cached/local assets): $e');
    }
  }

  /// Get ImageKit CDN URL for a given crop key (e.g. "tomato", "ragi", "onion")
  /// Optionally apply ImageKit real-time transformation parameters (width, quality)
  String? getCropUrl(String cropKey, {int? width, int? quality}) {
    final lower = cropKey.toLowerCase().trim();
    String? rawUrl = _cropImages[lower];
    rawUrl ??= 'https://ik.imagekit.io/hryaq9vppp/krushi_mithra/crops/$lower.jpg';

    if (rawUrl.contains('imagekit.io') && (width != null || quality != null)) {
      final transforms = <String>[];
      if (width != null) transforms.add('w-$width');
      if (quality != null) transforms.add('q-$quality');
      transforms.add('f-auto');

      final query = 'tr=${transforms.join(',')}';
      return rawUrl.contains('?') ? '$rawUrl&$query' : '$rawUrl?$query';
    }

    return rawUrl;
  }

  /// Get ImageKit CDN URL for general asset (e.g. "logo", "farm_bg")
  String? getGeneralUrl(String assetKey, {int? width, int? quality}) {
    final lower = assetKey.toLowerCase().trim();
    final rawUrl = _generalImages[lower];
    if (rawUrl == null || rawUrl.isEmpty) return null;

    if (rawUrl.contains('imagekit.io') && (width != null || quality != null)) {
      final transforms = <String>[];
      if (width != null) transforms.add('w-$width');
      if (quality != null) transforms.add('q-$quality');
      transforms.add('f-auto');

      final query = 'tr=${transforms.join(',')}';
      return rawUrl.contains('?') ? '$rawUrl&$query' : '$rawUrl?$query';
    }

    return rawUrl;
  }

  /// Get ImageKit CDN URL for machinery asset (e.g. "machinery_tractor_65hp", "machinery_road_roller")
  String? getMachineryUrl(String machineryKey, {int? width, int? quality}) {
    final lower = machineryKey.toLowerCase().trim();
    final rawUrl = _machineryImages[lower];
    if (rawUrl == null || rawUrl.isEmpty) return null;

    if (rawUrl.contains('imagekit.io') && (width != null || quality != null)) {
      final transforms = <String>[];
      if (width != null) transforms.add('w-$width');
      if (quality != null) transforms.add('q-$quality');
      transforms.add('f-auto');

      final query = 'tr=${transforms.join(',')}';
      return rawUrl.contains('?') ? '$rawUrl&$query' : '$rawUrl?$query';
    }

    return rawUrl;
  }

  /// Check if a crop has a remote CDN URL available
  bool hasCropUrl(String cropKey) => _cropImages.containsKey(cropKey.toLowerCase().trim());

  /// Check if a machinery image has a remote CDN URL available
  bool hasMachineryUrl(String machineryKey) => _machineryImages.containsKey(machineryKey.toLowerCase().trim());
}
