import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';

import '../../models/restaurant.dart';
import '../../services/location_service.dart';
import '../../services/restaurants_service.dart';
import '../../widgets/osm_location_picker.dart';
import '../../widgets/owner_reviews_panel.dart';

class OwnerRestaurantEditScreen extends StatefulWidget {
  const OwnerRestaurantEditScreen({
    super.key,
    required this.restaurantId,
    this.initial,
  });

  final String restaurantId;
  final Restaurant? initial;

  @override
  State<OwnerRestaurantEditScreen> createState() => _OwnerRestaurantEditScreenState();
}

class _OwnerRestaurantEditScreenState extends State<OwnerRestaurantEditScreen> {
  final _nameController = TextEditingController();
  LatLng? _selected;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Restaurant? r = widget.initial;
    r ??= await RestaurantsService.instance.fetchMyRestaurantById(widget.restaurantId);

    if (!mounted) return;

    if (r != null) {
      _nameController.text = r.name;
      if (r.hasValidLocation) {
        _selected = LatLng(r.lat, r.lng);
      }
    }

    if (_selected == null && !kIsWeb) {
      _selected = await LocationService.instance.getCurrentLatLng();
    }
    _selected ??= kDefaultMapCenter;

    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a restaurant name')),
      );
      return;
    }
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a location on the map')),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await RestaurantsService.instance.updateRestaurant(
        restaurantId: widget.restaurantId,
        name: name,
        lat: _selected!.latitude,
        lng: _selected!.longitude,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save: $e')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit restaurant')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Restaurant name',
                    hintText: 'e.g. Pizza Palace',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 16),
                Text(
                  'Restaurant location',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'Set the exact spot customers and couriers will navigate to.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 10),
                OsmLocationPicker(
                  selected: _selected,
                  initialCenter: _selected,
                  onSelected: (p) => setState(() => _selected = p),
                  height: 280,
                ),
                const SizedBox(height: 20),
                Text(
                  'Ratings & reviews',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                OwnerReviewsPanel(restaurantId: widget.restaurantId),
                const SizedBox(height: 24),
                SizedBox(
                  height: 48,
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Save restaurant'),
                  ),
                ),
              ],
            ),
    );
  }
}
