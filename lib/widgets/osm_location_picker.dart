import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';
import '../services/place_search_service.dart';

/// OpenStreetMap picker: search places, tap map, or use GPS.
class OsmLocationPicker extends StatefulWidget {
  const OsmLocationPicker({
    super.key,
    required this.selected,
    required this.onSelected,
    this.height = 260,
    this.initialCenter,
    this.onPlaceLabel,
  });

  final LatLng? selected;
  final ValueChanged<LatLng> onSelected;
  final double height;
  final LatLng? initialCenter;
  final ValueChanged<String>? onPlaceLabel;

  @override
  State<OsmLocationPicker> createState() => _OsmLocationPickerState();
}

class _OsmLocationPickerState extends State<OsmLocationPicker> {
  final MapController _mapController = MapController();
  final TextEditingController _searchController = TextEditingController();
  bool _locating = false;
  bool _searching = false;
  List<PlaceResult> _results = const [];
  Timer? _debounce;

  LatLng get _center =>
      widget.selected ??
      widget.initialCenter ??
      LocationService.instance.initialCenter();

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant OsmLocationPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected != null &&
        widget.selected != oldWidget.selected &&
        widget.selected != _mapController.camera.center) {
      _mapController.move(widget.selected!, _mapController.camera.zoom);
    }
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      final results = await PlaceSearchService.instance.search(value);
      if (!mounted) return;
      setState(() {
        _searching = false;
        _results = results;
      });
    });
  }

  void _selectPlace(PlaceResult place) {
    _searchController.text = place.displayName.split(',').first;
    setState(() => _results = const []);
    _mapController.move(place.point, 16);
    widget.onSelected(place.point);
    widget.onPlaceLabel?.call(place.displayName);
  }

  Future<void> _useMyLocation() async {
    setState(() => _locating = true);
    try {
      final point = await LocationService.instance.getCurrentLatLng();
      if (!mounted) return;
      if (point == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not get GPS. Enable location permission or tap the map.'),
          ),
        );
        return;
      }
      _mapController.move(point, 16);
      widget.onSelected(point);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            'Map picker is available in the mobile app. Enter coordinates manually or use the app on a phone.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }

    final pin = widget.selected ?? _center;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search place (street, area, city…)',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searching
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : (_searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _results = const []);
                        },
                      )
                    : null),
            border: const OutlineInputBorder(),
            isDense: true,
          ),
          onChanged: _onSearchChanged,
        ),
        if (_results.isNotEmpty)
          Card(
            margin: const EdgeInsets.only(top: 4),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _results.length.clamp(0, 5),
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final place = _results[i];
                return ListTile(
                  dense: true,
                  leading: const Icon(Icons.place_outlined, size: 20),
                  title: Text(
                    place.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  onTap: () => _selectPlace(place),
                );
              },
            ),
          ),
        const SizedBox(height: 8),
        SizedBox(
          height: widget.height,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _center,
                    initialZoom: 15,
                    onTap: (_, point) => widget.onSelected(point),
                    interactionOptions: const InteractionOptions(
                      flags: InteractiveFlag.all,
                    ),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.example.finalpro',
                    ),
                    if (widget.selected != null)
                      MarkerLayer(
                        markers: [
                          Marker(
                            point: widget.selected!,
                            width: 44,
                            height: 44,
                            child: const Icon(
                              Icons.location_on,
                              color: Colors.red,
                              size: 44,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                Positioned(
                  left: 8,
                  top: 8,
                  child: Material(
                    color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      child: Text(
                        'Tap map to fine-tune',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                '${pin.latitude.toStringAsFixed(5)}, ${pin.longitude.toStringAsFixed(5)}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontFamily: 'monospace',
                    ),
              ),
            ),
            FilledButton.tonalIcon(
              onPressed: _locating ? null : _useMyLocation,
              icon: _locating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.my_location, size: 18),
              label: const Text('My location'),
            ),
          ],
        ),
      ],
    );
  }
}
