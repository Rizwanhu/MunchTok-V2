import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../models/dish.dart';
import '../../models/menu_search_filters.dart';
import '../../services/menu_search_service.dart';
import '../../theme/app_theme.dart';
import 'dish_detail_screen.dart';

class CustomerSearchResultsScreen extends StatefulWidget {
  const CustomerSearchResultsScreen({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<CustomerSearchResultsScreen> createState() => _CustomerSearchResultsScreenState();
}

class _CustomerSearchResultsScreenState extends State<CustomerSearchResultsScreen> {
  final _queryController = TextEditingController();
  final _queryFocus = FocusNode();

  Future<MenuSearchOutcome>? _future;
  String _stageMessage = '';

  static const _exampleQueries = [
    'Something spicy and vegetarian under 500',
    "What's popular near me right now",
    "I want sushi but I'm gluten-free",
  ];

  @override
  void initState() {
    super.initState();
    _queryController.text = widget.initialQuery;
    final q = widget.initialQuery.trim();
    if (q.isNotEmpty) {
      _future = _runSearch(q);
    }
  }

  @override
  void dispose() {
    _queryController.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  Future<MenuSearchOutcome> _runSearch(String raw) {
    setState(() => _stageMessage = '');
    return MenuSearchService.instance.search(
      raw,
      onStage: (s) {
        if (mounted) setState(() => _stageMessage = s);
      },
    );
  }

  void _submit(String raw) {
    final q = raw.trim();
    if (q.isEmpty) return;
    _queryFocus.unfocus();
    setState(() => _future = _runSearch(q));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textPrimary),
                  ),
                  Expanded(child: _SearchBar(
                    controller: _queryController,
                    focusNode: _queryFocus,
                    onSubmitted: _submit,
                  )),
                  const SizedBox(width: 4),
                  FilledButton(
                    onPressed: () => _submit(_queryController.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.accent,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: Text('Search', style: GoogleFonts.dmSans(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
            if (_future == null) ...[
              Expanded(child: _LandingBody(
                examples: _exampleQueries,
                onExample: (q) {
                  _queryController.text = q;
                  _submit(q);
                },
              )),
            ] else
              Expanded(
                child: FutureBuilder<MenuSearchOutcome>(
                  future: _future,
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return _LoadingState(message: _stageMessage);
                    }
                    if (snap.hasError) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Search failed: ${snap.error}',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.dmSans(color: AppColors.textSecondary),
                          ),
                        ),
                      );
                    }
                    final outcome = snap.data!;
                    if (outcome.results.isEmpty) {
                      return _EmptyState(
                        query: outcome.query,
                        onTryExample: (q) {
                          _queryController.text = q;
                          _submit(q);
                        },
                      );
                    }
                    return _ResultsList(outcome: outcome);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.focusNode,
    required this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final void Function(String) onSubmitted;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        onSubmitted: onSubmitted,
        textInputAction: TextInputAction.search,
        style: GoogleFonts.dmSans(color: AppColors.textPrimary, fontSize: 15),
        decoration: InputDecoration(
          hintText: 'Ask in plain language…',
          hintStyle: GoogleFonts.dmSans(color: AppColors.textMuted, fontSize: 15),
          prefixIcon: const Icon(Icons.auto_awesome_rounded, color: AppColors.accent, size: 22),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        ),
      ),
    );
  }
}

class _LandingBody extends StatelessWidget {
  const _LandingBody({required this.examples, required this.onExample});

  final List<String> examples;
  final void Function(String) onExample;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'Menu search',
          style: GoogleFonts.bebasNeue(
            fontSize: 36,
            color: AppColors.textPrimary,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Describe what you want — we turn it into cuisine, dietary rules, price, popularity, and distance, then search the real menu (not just dish names).',
          style: GoogleFonts.dmSans(
            color: AppColors.textSecondary,
            fontSize: 14,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Try an example',
          style: GoogleFonts.dmSans(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 12),
        for (final q in examples) ...[
          Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: () => onExample(q),
              borderRadius: BorderRadius.circular(14),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    const Icon(Icons.north_east_rounded, color: AppColors.accent, size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        q,
                        style: GoogleFonts.dmSans(
                          color: AppColors.textPrimary,
                          fontSize: 14,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _LoadingState extends StatelessWidget {
  const _LoadingState({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              message.isEmpty ? 'Working…' : message,
              textAlign: TextAlign.center,
              style: GoogleFonts.dmSans(
                color: AppColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.query, required this.onTryExample});

  final String query;
  final void Function(String) onTryExample;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Icon(Icons.search_off_rounded, size: 48, color: AppColors.textMuted.withValues(alpha: 0.8)),
        const SizedBox(height: 16),
        Text(
          'No dishes matched',
          style: GoogleFonts.dmSans(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Nothing in the database satisfied your structured filters for:\n"$query"\n\nTry widening price or removing a dietary filter, or add more dishes with the right tags in the owner app.',
          style: GoogleFonts.dmSans(color: AppColors.textSecondary, height: 1.45),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => onTryExample('Something spicy and vegetarian under 500'),
          style: FilledButton.styleFrom(backgroundColor: AppColors.accent),
          child: const Text('Try sample query'),
        ),
      ],
    );
  }
}

class _ResultsList extends StatelessWidget {
  const _ResultsList({required this.outcome});

  final MenuSearchOutcome outcome;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (outcome.locationMessage != null) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.warning.withValues(alpha: 0.35)),
            ),
            child: Text(
              outcome.locationMessage!,
              style: GoogleFonts.dmSans(
                color: AppColors.textPrimary,
                fontSize: 13,
              ),
            ),
          ),
        ],
        Text(
          '${outcome.results.length} result${outcome.results.length == 1 ? '' : 's'}',
          style: GoogleFonts.dmSans(
            color: AppColors.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Interpreted filters',
          style: GoogleFonts.dmSans(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _filterChips(outcome.filters),
        ),
        const SizedBox(height: 16),
        ...outcome.results.map((dish) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _DishResultCard(
                dish: dish,
                filterHint: _filterSummary(outcome.filters),
                onOpen: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DishDetailScreen(dish: dish),
                    ),
                  );
                },
              ),
            )),
      ],
    );
  }
}

List<Widget> _filterChips(MenuSearchFilters f) {
  final chips = <Widget>[];
  for (final d in f.dietaryFlags) {
    chips.add(_chip(d, Icons.restaurant_menu_rounded));
  }
  if (f.maxPrice != null) {
    chips.add(_chip('≤ PKR ${f.maxPrice}', Icons.payments_outlined));
  }
  if (f.minPrice != null) {
    chips.add(_chip('≥ PKR ${f.minPrice}', Icons.payments_outlined));
  }
  if (f.cuisine != null && f.cuisine!.trim().isNotEmpty) {
    chips.add(_chip(f.cuisine!.trim(), Icons.public_rounded));
  }
  for (final k in f.cuisineKeywords.take(4)) {
    chips.add(_chip(k, Icons.tag_rounded));
  }
  if (f.popularity == PopularitySort.high) {
    chips.add(_chip('Popular', Icons.local_fire_department_rounded));
  }
  if (f.popularity == PopularitySort.trending) {
    chips.add(_chip('Trending / new', Icons.bolt_rounded));
  }
  if (f.distanceMode == DistanceMode.nearMe) {
    chips.add(_chip('Near you (${f.maxKm?.round() ?? 25} km)', Icons.near_me_rounded));
  }
  if (chips.isEmpty) {
    chips.add(_chip('Natural language', Icons.auto_awesome_rounded));
  }
  return chips;
}

Widget _chip(String label, IconData icon) {
  return Chip(
    avatar: Icon(icon, size: 16, color: AppColors.accent),
    label: Text(
      label,
      style: GoogleFonts.dmSans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
    backgroundColor: AppColors.surface,
    side: const BorderSide(color: AppColors.border),
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
  );
}

String _filterSummary(MenuSearchFilters f) {
  final parts = <String>[];
  if (f.dietaryFlags.isNotEmpty) parts.add(f.dietaryFlags.join(', '));
  if (f.maxPrice != null) parts.add('≤ PKR ${f.maxPrice}');
  if (f.minPrice != null) parts.add('≥ PKR ${f.minPrice}');
  if (f.cuisine != null && f.cuisine!.trim().isNotEmpty) parts.add(f.cuisine!.trim());
  if (f.cuisineKeywords.isNotEmpty) parts.add(f.cuisineKeywords.take(3).join(', '));
  if (f.popularity == PopularitySort.high) parts.add('popular');
  if (f.popularity == PopularitySort.trending) parts.add('trending');
  if (f.distanceMode == DistanceMode.nearMe) parts.add('near me');
  if (parts.isEmpty) return 'AI-ranked for your wording';
  return parts.join(' · ');
}

class _DishResultCard extends StatelessWidget {
  const _DishResultCard({
    required this.dish,
    required this.filterHint,
    required this.onOpen,
  });

  final Dish dish;
  final String filterHint;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final flags = dish.dietaryFlags.take(4).toList();

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onOpen,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(17)),
                child: SizedBox(
                  width: 112,
                  height: 112,
                  child: dish.mediaUrl.trim().isEmpty
                      ? const ColoredBox(color: AppColors.surfaceAlt)
                      : Image.network(
                          dish.mediaUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const ColoredBox(color: AppColors.surfaceAlt),
                        ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dish.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'PKR ${dish.price}',
                        style: GoogleFonts.bebasNeue(
                          color: AppColors.accent,
                          fontSize: 22,
                          letterSpacing: 0.5,
                        ),
                      ),
                      if (flags.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: flags
                              .map(
                                (f) => Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    f.toString(),
                                    style: GoogleFonts.dmSans(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.accentSoft,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Text(
                        filterHint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.dmSans(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
