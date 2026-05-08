import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SimulatorService {
  SimulatorService._();
  static final SimulatorService instance = SimulatorService._();

  Timer? _timer;
  final _db = Supabase.instance.client;
  bool _isRunning = false;

  void start() {
    if (_timer != null) return;
    // Tick every 1 second (1Hz) as required by the SRS
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> _tick() async {
    if (_isRunning) return; // Prevent overlapping ticks if database is slow
    _isRunning = true;

    try {
      final user = _db.auth.currentUser;
      if (user == null) return;

      // 1. Verify user is an owner
      final userData = await _db.from('users').select('role').eq('id', user.id).maybeSingle();
      if (userData == null || userData['role'] != 'owner') return;

      // 2. Get owner's restaurants
      final restaurants = await _db.from('restaurants').select('id, lat, lng').eq('owner_id', user.id);
      if (restaurants.isEmpty) return;
      
      final restaurantIds = restaurants.map((r) => r['id']).toList();

      // 3. Fetch active out_for_delivery orders for this owner's restaurants
      final orders = await _db
          .from('orders')
          .select()
          .eq('status', 'out_for_delivery')
          .inFilter('restaurant_id', restaurantIds);

      // 4. Move each courier
      for (final order in orders) {
        await _simulateOrderMovement(order, restaurants);
      }
    } catch (e) {
      debugPrint('Simulator tick error: $e');
    } finally {
      _isRunning = false;
    }
  }

  Future<void> _simulateOrderMovement(Map<String, dynamic> order, List<dynamic> restaurants) async {
    final orderId = order['id'];
    final dropoffLat = order['dropoff_lat'] as double;
    final dropoffLng = order['dropoff_lng'] as double;
    
    // If courier coords are null, start them at the restaurant
    double currentLat = order['courier_lat'] != null ? (order['courier_lat'] as num).toDouble() : 0.0;
    double currentLng = order['courier_lng'] != null ? (order['courier_lng'] as num).toDouble() : 0.0;

    if (order['courier_lat'] == null) {
      final restaurant = restaurants.firstWhere((r) => r['id'] == order['restaurant_id']);
      currentLat = (restaurant['lat'] as num).toDouble();
      currentLng = (restaurant['lng'] as num).toDouble();
    }

    // Calculate distance (simple Euclidean for hackathon, since it's short distances)
    final dLat = dropoffLat - currentLat;
    final dLng = dropoffLng - currentLng;
    final distance = sqrt(dLat * dLat + dLng * dLng);

    // If very close (approx 50 meters), mark as delivered
    if (distance < 0.0005) {
      await _db.from('orders').update({
        'status': 'delivered',
        'courier_lat': dropoffLat,
        'courier_lng': dropoffLng,
      }).eq('id', orderId);
      return;
    }

    // Move courier by a fixed step (e.g., 0.0002 degrees per second ~ 20 meters/sec)
    // This also acts as our speed cap for NFR-2.4 (Deliveries > 5km)
    const speed = 0.0002; 
    final ratio = speed / distance;
    
    final newLat = currentLat + (dLat * ratio);
    final newLng = currentLng + (dLng * ratio);

    await _db.from('orders').update({
      'courier_lat': newLat,
      'courier_lng': newLng,
    }).eq('id', orderId);
  }
}
