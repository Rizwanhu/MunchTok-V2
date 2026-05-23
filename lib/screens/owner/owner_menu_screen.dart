import 'package:flutter/material.dart';

import '../../models/dish.dart';
import '../../models/restaurant.dart';
import '../../services/owner_menu_service.dart';
import '../../services/promo_service.dart';
import '../../services/restaurants_service.dart';
import '../../services/reviews_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/restaurant_rating_badge.dart';
import '../../widgets/munch_ui.dart';
import 'owner_add_dish_screen.dart';
import 'owner_restaurant_edit_screen.dart';

class OwnerMenuScreen extends StatefulWidget {
  const OwnerMenuScreen({super.key});

  @override
  State<OwnerMenuScreen> createState() => _OwnerMenuScreenState();
}

class _OwnerMenuScreenState extends State<OwnerMenuScreen> {
  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<List<Dish>>? _future;
  String? _activeRestaurantId;
  Restaurant? _restaurant;
  RestaurantRatingSummary? _restaurantRating;
  Map<String, RestaurantRatingSummary> _dishRatings = const {};

  Future<void> _reload() async {
    setState(() {
      _future = null;
      _activeRestaurantId = null;
      _restaurant = null;
      _restaurantRating = null;
      _dishRatings = const {};
    });

    final restaurantId = await OwnerMenuService.instance.ensureMyRestaurantExists();
    Restaurant? restaurant;
    RestaurantRatingSummary? rating;
    Map<String, RestaurantRatingSummary> dishRatings = const {};
    List<Dish> dishes = const [];

    if (restaurantId != null && restaurantId.trim().isNotEmpty) {
      restaurant = await RestaurantsService.instance.fetchMyRestaurantById(restaurantId);
      rating = await ReviewsService.instance.fetchRestaurantRating(restaurantId);
      dishes = await OwnerMenuService.instance.fetchMyDishes();
      if (dishes.isNotEmpty) {
        dishRatings = await ReviewsService.instance.fetchRatingsForDishes(
          dishes.map((d) => d.id).toList(),
        );
        final promos = await PromoService.instance.fetchActiveForDishes(
          dishes.map((d) => d.id).toList(),
        );
        dishes = dishes.map((d) => d.withPromo(promos[d.id])).toList();
      }
    }
    if (!mounted) return;

    setState(() {
      _activeRestaurantId = restaurantId;
      _restaurant = restaurant;
      _restaurantRating = rating;
      _dishRatings = dishRatings;
      _future = Future.value(dishes);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        actions: [
          IconButton(
            onPressed: () => _reload(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final id = _activeRestaurantId;
          if (id == null || id.trim().isEmpty) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('No restaurant found for this owner')),
            );
            return;
          }
          final added = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => OwnerAddDishScreen(restaurantId: id),
            ),
          );
          if (added == true) await _reload();
        },
        icon: const Icon(Icons.add),
        label: const Text('Add dish'),
      ),
      body: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const MunchScreenIntro(
              title: 'Your menu',
              subtitle: 'Manage dishes, delivery fees, and restaurant profile',
            ),
            Expanded(
              child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_activeRestaurantId != null &&
                _activeRestaurantId!.trim().isNotEmpty) ...[
              Card(
                color: Theme.of(context).colorScheme.primaryContainer.withValues(alpha: 0.35),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final id = _activeRestaurantId;
                    if (id == null) return;
                    final saved = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => OwnerRestaurantEditScreen(
                          restaurantId: id,
                          initial: _restaurant,
                        ),
                      ),
                    );
                    if (saved == true) await _reload();
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.store_mall_directory_outlined,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Your restaurant',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              Text(
                                _restaurant?.name.trim().isNotEmpty == true
                                    ? _restaurant!.name
                                    : 'Tap to set name & location',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              if (_restaurant != null && !_restaurant!.hasValidLocation)
                                Text(
                                  'Location not set — tap to pick on map',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                        color: Theme.of(context).colorScheme.error,
                                      ),
                                ),
                              if (_restaurantRating != null) ...[
                                const SizedBox(height: 6),
                                RestaurantRatingBadge(summary: _restaurantRating),
                              ],
                            ],
                          ),
                        ),
                        const Icon(Icons.edit_location_alt_outlined),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ] else if (_future != null) ...[
              Card(
                color: Theme.of(context).colorScheme.errorContainer.withValues(alpha: 0.25),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded,
                          color: Theme.of(context).colorScheme.error),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'No restaurant linked yet. Check Supabase RLS on '
                          '`restaurants` (owners must be allowed to insert/select their row). '
                          'Tap refresh or re-open this tab.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            Expanded(
              child: _future == null
                  ? const Center(child: CircularProgressIndicator())
                  : FutureBuilder<List<Dish>>(
                      future: _future,
                      builder: (context, snap) {
                        if (!snap.hasData) {
                          return const Center(child: CircularProgressIndicator());
                        }
                        final dishes = snap.data ?? const [];
                        if (dishes.isEmpty) {
                          return const MunchEmptyState(
                            icon: Icons.no_food_outlined,
                            title: 'No dishes yet',
                            subtitle: 'Tap “Add dish” to upload your first menu item with video.',
                          );
                        }
                        return ListView.separated(
                          itemCount: dishes.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (context, i) {
                            final d = dishes[i];
                            return MunchListCard(
                              onTap: () async {
                                final id = _activeRestaurantId;
                                if (id == null) return;
                                final saved = await Navigator.of(context).push<bool>(
                                  MaterialPageRoute(
                                    builder: (_) => OwnerAddDishScreen(
                                      restaurantId: id,
                                      existing: d,
                                    ),
                                  ),
                                );
                                if (saved == true) await _reload();
                              },
                              leading: const MunchAccentAvatar(
                                icon: Icons.fastfood_outlined,
                                radius: 22,
                              ),
                              title: d.name,
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text('Rs ${d.price}'),
                                      const SizedBox(width: 8),
                                      Text(
                                        d.deliveryFee == 0
                                            ? '· Free delivery'
                                            : '· Delivery Rs ${d.deliveryFee}',
                                        style: Theme.of(context).textTheme.bodySmall,
                                      ),
                                    ],
                                  ),
                                  if (d.hasActivePromo) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Promo: ${d.activePromo!.feedLabel}',
                                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                            color: AppColors.success,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ],
                                  if (_dishRatings[d.id] != null) ...[
                                    const SizedBox(height: 4),
                                    RestaurantRatingBadge(
                                      summary: _dishRatings[d.id],
                                      compact: true,
                                    ),
                                  ],
                                ],
                              ),
                              trailing: Icon(
                                Icons.edit_outlined,
                                color: Theme.of(context).colorScheme.outline,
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
            ),
          ],
        ),
      ),
    );
  }
}

