import 'dart:math' as math;

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:geolocator/geolocator.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish.dart';
import '../models/menu_search_filters.dart';
import 'ai_service.dart';
import 'promo_service.dart';

class MenuSearchOutcome {
  const MenuSearchOutcome({
    required this.query,
    required this.filters,
    required this.results,
    this.userLat,
    this.userLng,
    this.locationMessage,
  });

  final String query;
  final MenuSearchFilters filters;
  final List<Dish> results;
  final double? userLat;
  final double? userLng;
  final String? locationMessage;
}

/// NL menu search: LLM → structured filters → Supabase → optional geo filter → AI rerank.
class MenuSearchService {
  MenuSearchService._();
  static final MenuSearchService instance = MenuSearchService._();

  SupabaseClient get _db => Supabase.instance.client;

  static double haversineKm(double lat1, double lon1, double lat2, double lon2) {
    const earthKm = 6371.0;
    double rad(double d) => d * math.pi / 180.0;
    final dLat = rad(lat2 - lat1);
    final dLon = rad(lon2 - lon1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.sin(dLon / 2) * math.sin(dLon / 2);
    final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
    return earthKm * c;
  }

  Future<MenuSearchOutcome> search(
    String rawQuery, {
    void Function(String stage)? onStage,
  }) async {
    final query = rawQuery.trim();
    if (query.isEmpty) {
      return MenuSearchOutcome(query: query, filters: MenuSearchFilters.empty(), results: const []);
    }

    onStage?.call('Understanding your request…');
    var filters = MenuSearchFilters.fromAiJson(await AIService.instance.parseMenuSearch(query));
    filters = MenuSearchFilters.applyLocalHeuristics(filters, query);

    onStage?.call('Fetching menus…');
    final loc = await _resolveUserLocation(filters);
    final rows = await _fetchDishRows(filters);
    var candidates = rows.map((e) => Map<String, dynamic>.from(e)).toList();

    candidates = _applyRestaurantDistance(
      candidates,
      filters: filters,
      userLat: loc.lat,
      userLng: loc.lng,
    );

    candidates = _applyMinPrice(candidates, filters.minPrice);

    candidates = _applyDietaryPostFilter(candidates, filters.dietaryFlags);

    candidates = _sortCandidates(candidates, filters);

    final dishes = candidates.map(Dish.fromJson).toList();
    final promos = await PromoService.instance.fetchActiveForDishes(
      dishes.map((d) => d.id).toList(),
    );
    final dishesWithPromos = dishes
        .map((d) => d.withPromo(promos[d.id]))
        .toList();
    final forRank = candidates.take(80).toList();

    onStage?.call('Ranking best matches…');
    final rankedIds = await AIService.instance.rankDishIdsForQuery(
      query: query,
      candidateDishes: forRank,
      userLat: loc.lat,
      userLng: loc.lng,
      maxReturn: 40,
    );

    final ordered = _orderByRankedIds(dishesWithPromos, rankedIds);

    return MenuSearchOutcome(
      query: query,
      filters: filters,
      results: ordered.take(40).toList(),
      userLat: loc.lat,
      userLng: loc.lng,
      locationMessage: loc.message,
    );
  }

  Future<({double? lat, double? lng, String? message})> _resolveUserLocation(MenuSearchFilters filters) async {
    if (filters.distanceMode != DistanceMode.nearMe) {
      return (lat: null, lng: null, message: null);
    }

    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        final fb = _fallbackFromEnv();
        if (fb != null) {
          return (lat: fb.$1, lng: fb.$2, message: 'Location services off — using fallback area from app config.');
        }
        return (lat: null, lng: null, message: 'Location services off — distance filter skipped.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        final fb = _fallbackFromEnv();
        if (fb != null) {
          return (lat: fb.$1, lng: fb.$2, message: 'Location permission denied — using fallback coordinates.');
        }
        return (lat: null, lng: null, message: 'Location permission denied — distance filter skipped.');
      }

      final p = await Geolocator.getCurrentPosition();
      return (lat: p.latitude, lng: p.longitude, message: null);
    } catch (_) {
      final fb = _fallbackFromEnv();
      if (fb != null) {
        return (lat: fb.$1, lng: fb.$2, message: 'Could not read GPS — using fallback coordinates.');
      }
      return (lat: null, lng: null, message: 'Could not read GPS — distance filter skipped.');
    }
  }

  (double, double)? _fallbackFromEnv() {
    final la = double.tryParse(dotenv.env['SEARCH_FALLBACK_LAT'] ?? '');
    final lo = double.tryParse(dotenv.env['SEARCH_FALLBACK_LNG'] ?? '');
    if (la == null || lo == null) return null;
    return (la, lo);
  }

  Future<List<Map<String, dynamic>>> _fetchDishRows(MenuSearchFilters filters) async {
    const extendedSelect =
        'id, restaurant_id, name, description, price, media_url, dietary_flags, created_at, cuisine, popularity_score, restaurants(lat,lng,name)';
    const basicSelect =
        'id, restaurant_id, name, description, price, media_url, dietary_flags, created_at, restaurants(lat,lng,name)';

    Future<List<Map<String, dynamic>>> exec(String select) async {
      dynamic q = _db.from('dishes').select(select);

      if (filters.maxPrice != null) {
        q = q.lte('price', filters.maxPrice!);
      }
      if (filters.minPrice != null) {
        q = q.gte('price', filters.minPrice!);
      }
      if (filters.dietaryFlags.isNotEmpty) {
        q = q.contains('dietary_flags', filters.dietaryFlags);
      }

      final orTokens = <String>{
        ...filters.textSearchTerms.map((e) => e.trim()).where((e) => e.length >= 2),
        ...filters.cuisineKeywords.map((e) => e.trim()).where((e) => e.length >= 2),
        if (filters.cuisine != null && filters.cuisine!.trim().length >= 2) filters.cuisine!.trim(),
      };

      if (orTokens.isNotEmpty) {
        final orParts = orTokens
            .take(10)
            .map((k) => 'name.ilike.%${_escapeLike(k)}%,description.ilike.%${_escapeLike(k)}%')
            .join(',');
        q = q.or(orParts);
      }

      final canPopOrder = select.contains('popularity_score');
      if (filters.popularity == PopularitySort.high && canPopOrder) {
        q = q.order('popularity_score', ascending: false);
      } else if (filters.popularity == PopularitySort.trending) {
        q = q.order('created_at', ascending: false);
      } else {
        q = q.order('created_at', ascending: false);
      }

      final rows = await q.limit(200);
      return (rows as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }

    try {
      return await exec(extendedSelect);
    } catch (_) {
      return await exec(basicSelect);
    }
  }

  List<Map<String, dynamic>> _applyRestaurantDistance(
    List<Map<String, dynamic>> rows, {
    required MenuSearchFilters filters,
    required double? userLat,
    required double? userLng,
  }) {
    if (filters.distanceMode != DistanceMode.nearMe) return rows;
    if (userLat == null || userLng == null) return rows;

    final maxKm = filters.maxKm ?? 25.0;
    final out = <Map<String, dynamic>>[];
    for (final r in rows) {
      final rest = r['restaurants'];
      if (rest is! Map) continue;
      final lat = (rest['lat'] as num?)?.toDouble();
      final lng = (rest['lng'] as num?)?.toDouble();
      if (lat == null || lng == null) continue;
      if (lat == 0 && lng == 0) continue;

      final d = haversineKm(userLat, userLng, lat, lng);
      if (d <= maxKm) {
        final copy = Map<String, dynamic>.from(r);
        copy['_distance_km'] = d;
        out.add(copy);
      }
    }
    return out;
  }

  List<Map<String, dynamic>> _applyMinPrice(List<Map<String, dynamic>> rows, num? minPrice) {
    if (minPrice == null) return rows;
    return rows.where((r) => ((r['price'] as num?) ?? 0) >= minPrice).toList();
  }

  /// Same logic as Supabase `contains`, but tolerant of casing/labels in stored flags.
  List<Map<String, dynamic>> _applyDietaryPostFilter(
    List<Map<String, dynamic>> rows,
    List<String> required,
  ) {
    if (required.isEmpty) return rows;
    return rows.where((r) {
      final raw = (r['dietary_flags'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
      final have = MenuSearchFilters.normalizeDietaryTokens(raw).toSet();
      for (final req in required) {
        if (!have.contains(req)) return false;
      }
      return true;
    }).toList();
  }

  List<Map<String, dynamic>> _sortCandidates(List<Map<String, dynamic>> rows, MenuSearchFilters filters) {
    final copy = List<Map<String, dynamic>>.from(rows);

    int popScore(Map<String, dynamic> r) {
      final v = r['popularity_score'];
      if (v is num) return v.round();
      return 0;
    }

    double? dist(Map<String, dynamic> r) => (r['_distance_km'] as double?);

    copy.sort((a, b) {
      if (filters.popularity == PopularitySort.high) {
        final c = popScore(b).compareTo(popScore(a));
        if (c != 0) return c;
      }
      final da = dist(a);
      final db = dist(b);
      if (da != null && db != null && da.compareTo(db) != 0) {
        return da.compareTo(db);
      }
      final ca = DateTime.tryParse(a['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      final cb = DateTime.tryParse(b['created_at']?.toString() ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0);
      return cb.compareTo(ca);
    });
    return copy;
  }

  List<Dish> _orderByRankedIds(List<Dish> dishes, List<String> rankedIds) {
    if (rankedIds.isEmpty) return dishes;
    final byId = {for (final d in dishes) d.id: d};
    final out = <Dish>[];
    for (final id in rankedIds) {
      final d = byId[id];
      if (d != null) out.add(d);
    }
    for (final d in dishes) {
      if (!out.any((x) => x.id == d.id)) out.add(d);
    }
    return out;
  }
}

String _escapeLike(String s) => s.replaceAll('%', r'\%').replaceAll('_', r'\_');
