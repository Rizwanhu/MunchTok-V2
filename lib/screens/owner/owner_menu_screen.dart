import 'package:flutter/material.dart';

import '../../models/dish.dart';
import '../../services/app_prefs.dart';
import '../../services/owner_menu_service.dart';
import 'owner_add_dish_screen.dart';

class OwnerMenuScreen extends StatefulWidget {
  const OwnerMenuScreen({super.key});

  @override
  State<OwnerMenuScreen> createState() => _OwnerMenuScreenState();
}

class _OwnerMenuScreenState extends State<OwnerMenuScreen> {
  final _restaurantId =
      TextEditingController(text: AppPrefs.ownerRestaurantId ?? '');
  Future<List<Dish>>? _future;

  @override
  void dispose() {
    _restaurantId.dispose();
    super.dispose();
  }

  void _load() {
    final id = _restaurantId.text.trim();
    if (id.isEmpty) return;
    AppPrefs.setOwnerRestaurantId(id);
    setState(() {
      _future = OwnerMenuService.instance.fetchByRestaurant(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final id = _restaurantId.text.trim();
          if (id.isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Enter restaurant id first')),
            );
            return;
          }
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => OwnerAddDishScreen(restaurantId: id),
            ),
          );
          _load();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _restaurantId,
              decoration: const InputDecoration(
                labelText: 'Restaurant ID (demo)',
                border: OutlineInputBorder(),
                helperText: 'For now paste your Supabase restaurants.id here.',
              ),
              onSubmitted: (_) => _load(),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _future == null
                  ? const Center(child: Text('Enter restaurant id to load dishes'))
                  : FutureBuilder<List<Dish>>(
                      future: _future,
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final dishes = snap.data ?? const [];
                        if (dishes.isEmpty) {
                          return const Center(child: Text('No dishes yet'));
                        }
                        return ListView.separated(
                          itemCount: dishes.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 12),
                          itemBuilder: (context, i) {
                            final d = dishes[i];
                            return Material(
                              color: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            d.name,
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text('Rs ${d.price}'),
                                        ],
                                      ),
                                    ),
                                    const Icon(Icons.chevron_right),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

