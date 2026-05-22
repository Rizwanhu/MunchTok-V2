import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Default map center (Lahore) when GPS is unavailable.
const kDefaultMapCenter = LatLng(31.5204, 74.3587);

class LocationService {
  LocationService._();

  static final LocationService instance = LocationService._();

  Future<LatLng?> getCurrentLatLng() async {
    if (kIsWeb) return null;

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) return null;

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      final p = await Geolocator.getCurrentPosition();
      return LatLng(p.latitude, p.longitude);
    } catch (e) {
      debugPrint('LocationService: $e');
      return null;
    }
  }

  LatLng initialCenter({double? lat, double? lng}) {
    if (lat != null && lng != null && (lat != 0 || lng != 0)) {
      return LatLng(lat, lng);
    }
    return kDefaultMapCenter;
  }
}
