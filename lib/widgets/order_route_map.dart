import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../models/restaurant.dart';
import '../services/restaurants_service.dart';

/// OSM map: restaurant (store icon), customer dropoff, line between them, optional courier.
class OrderRouteMap extends StatelessWidget {
  const OrderRouteMap({
    super.key,
    required this.restaurantId,
    required this.dropoffLat,
    required this.dropoffLng,
    this.courierLat,
    this.courierLng,
    this.height = 280,
  });

  final String restaurantId;
  final double dropoffLat;
  final double dropoffLng;
  final double? courierLat;
  final double? courierLng;
  final double height;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Restaurant?>(
      future: RestaurantsService.instance.fetchById(restaurantId),
      builder: (context, snap) {
        if (!snap.hasData) {
          return SizedBox(
            height: height,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final restaurant = snap.data;
        if (restaurant == null || !restaurant.hasValidLocation) {
          return SizedBox(
            height: height,
            child: Center(
              child: Text(
                'Restaurant location not set yet.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          );
        }

        final restPoint = LatLng(restaurant.lat, restaurant.lng);
        final dropPoint = LatLng(dropoffLat, dropoffLng);
        final courierPoint = courierLat != null && courierLng != null
            ? LatLng(courierLat!, courierLng!)
            : null;

        final bounds = LatLngBounds.fromPoints([
          restPoint,
          dropPoint,
          if (courierPoint != null) courierPoint,
        ]);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Delivery route', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SizedBox(
              height: height,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: FlutterMap(
                  options: MapOptions(
                    initialCameraFit: CameraFit.bounds(
                      bounds: bounds,
                      padding: const EdgeInsets.all(48),
                    ),
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.finalpro',
                    ),
                    PolylineLayer(
                      polylines: [
                        Polyline(
                          points: [restPoint, dropPoint],
                          color: Theme.of(context).colorScheme.primary,
                          strokeWidth: 4,
                        ),
                      ],
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: restPoint,
                          width: 48,
                          height: 48,
                          child: Container(
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Theme.of(context).colorScheme.primary,
                                width: 2,
                              ),
                            ),
                            child: Icon(
                              Icons.storefront,
                              color: Theme.of(context).colorScheme.primary,
                              size: 28,
                            ),
                          ),
                        ),
                        Marker(
                          point: dropPoint,
                          width: 44,
                          height: 44,
                          child: const Icon(
                            Icons.home,
                            color: Colors.red,
                            size: 44,
                          ),
                        ),
                        if (courierPoint != null)
                          Marker(
                            point: courierPoint,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.delivery_dining,
                              color: Colors.blue,
                              size: 44,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '${restaurant.name} → your address',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        );
      },
    );
  }
}
