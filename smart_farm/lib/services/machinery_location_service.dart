import 'package:flutter/foundation.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class MachineryLocationService {
  static final MachineryLocationService instance = MachineryLocationService._();
  MachineryLocationService._();

  final ValueNotifier<String> currentLocationNotifier = ValueNotifier<String>('Hyderabad');
  final ValueNotifier<bool> isDetectingLocation = ValueNotifier<bool>(false);

  String get currentLocation => currentLocationNotifier.value;

  void setLocation(String location) {
    if (location.trim().isNotEmpty && currentLocationNotifier.value != location) {
      currentLocationNotifier.value = location.trim();
    }
  }

  /// Automatically detect user's current GPS location and resolve city/district name
  Future<String> detectCurrentLocation({bool force = false}) async {
    // If already detected and not forcing, return existing
    if (!force && currentLocationNotifier.value != 'Hyderabad') {
      return currentLocationNotifier.value;
    }

    isDetectingLocation.value = true;
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        debugPrint('MachineryLocationService: Location services disabled');
        isDetectingLocation.value = false;
        return currentLocationNotifier.value;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          debugPrint('MachineryLocationService: Location permission denied');
          isDetectingLocation.value = false;
          return currentLocationNotifier.value;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        debugPrint('MachineryLocationService: Location permission permanently denied');
        isDetectingLocation.value = false;
        return currentLocationNotifier.value;
      }

      // Try quick last known position first
      Position? position = await Geolocator.getLastKnownPosition();
      
      // If none, get current position with 8s timeout
      position ??= await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 8),
        ),
      );

      final placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        // Find best city / locality descriptor
        String detectedCity = '';
        if (p.locality != null && p.locality!.trim().isNotEmpty) {
          detectedCity = p.locality!.trim();
        } else if (p.subAdministrativeArea != null && p.subAdministrativeArea!.trim().isNotEmpty) {
          detectedCity = p.subAdministrativeArea!.trim();
        } else if (p.administrativeArea != null && p.administrativeArea!.trim().isNotEmpty) {
          detectedCity = p.administrativeArea!.trim();
        }

        if (detectedCity.isNotEmpty) {
          currentLocationNotifier.value = detectedCity;
          debugPrint('MachineryLocationService: Successfully detected location: $detectedCity');
          isDetectingLocation.value = false;
          return detectedCity;
        }
      }
    } catch (e) {
      debugPrint('MachineryLocationService error detecting location: $e');
    }

    isDetectingLocation.value = false;
    return currentLocationNotifier.value;
  }
}
