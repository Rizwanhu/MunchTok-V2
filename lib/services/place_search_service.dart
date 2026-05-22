import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class PlaceResult {
  const PlaceResult({
    required this.displayName,
    required this.point,
  });

  final String displayName;
  final LatLng point;

  factory PlaceResult.fromNominatim(Map<String, dynamic> json) {
    return PlaceResult(
      displayName: (json['display_name'] ?? '').toString(),
      point: LatLng(
        double.parse(json['lat'].toString()),
        double.parse(json['lon'].toString()),
      ),
    );
  }
}

/// OpenStreetMap Nominatim place search (no API key).
class PlaceSearchService {
  PlaceSearchService._();

  static final PlaceSearchService instance = PlaceSearchService._();

  static const _userAgent = 'MunchTok/1.0 (com.example.finalpro)';

  Future<List<PlaceResult>> search(String query) async {
    final q = query.trim();
    if (q.length < 3) return const [];

    try {
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': q,
        'format': 'json',
        'limit': '8',
        'addressdetails': '0',
      });

      final response = await http.get(
        uri,
        headers: {'User-Agent': _userAgent},
      );

      if (response.statusCode != 200) return const [];

      final list = jsonDecode(response.body) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(PlaceResult.fromNominatim)
          .where((p) => p.displayName.isNotEmpty)
          .toList();
    } catch (e) {
      debugPrint('PlaceSearchService: $e');
      return const [];
    }
  }
}
