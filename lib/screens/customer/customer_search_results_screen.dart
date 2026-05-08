import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../models/dish.dart';
import '../../services/ai_service.dart';

class CustomerSearchResultsScreen extends StatefulWidget {
  const CustomerSearchResultsScreen({super.key, required this.initialQuery});

  final String initialQuery;

  @override
  State<CustomerSearchResultsScreen> createState() => _CustomerSearchResultsScreenState();
}

class _CustomerSearchResultsScreenState extends State<CustomerSearchResultsScreen> {
  final _queryController = TextEditingController();
  final _queryFocus = FocusNode();

  Future<_SearchResult>? _future;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  void initState() {
    super.initState();
    _queryController.text = widget.initialQuery;
    _future = _run(widget.initialQuery);
  }

  @override
  void dispose() {
    _queryController.dispose();
    _queryFocus.dispose();
    super.dispose();
  }

  void _submit(String raw) {
    final q = raw.trim();
    if (q.isEmpty) return;
    _queryFocus.unfocus();
    setState(() => _future = _run(q));
  }

  Future<_SearchResult> _run(String query) async {
    // SRS 7.4: Raw NL query -> LLM JSON filters -> Supabase query -> AI rerank.
    final parsed = await AIService.instance.parseMenuSearch(query);

    final dietary = <String>[
      ..._readStringList(parsed['dietary_flags']),
      ..._readStringList(parsed['dietary']), // allow SRS key shape
    ].map((e) => e.toLowerCase()).toSet().toList();

    final maxPrice = _readNum(parsed['max_price']);
    final cuisine = (parsed['cuisine'] ?? parsed['Cuisine'] ?? parsed['CUISINE'])?.toString().trim();

    var req = _db.from('dishes').select();

    // Fast lexical narrowing first (cheap): always include a text match if possible.
    final keywords = _keywords(query);
    if (keywords.isNotEmpty) {
      // PostgREST "or" syntax: ilike for name/description.
      final orParts = keywords
          .take(6)
          .map((k) => 'name.ilike.%${_escapeLike(k)}%,description.ilike.%${_escapeLike(k)}%')
          .join(',');
      req = req.or(orParts);
    }

    if (maxPrice != null) {
      req = req.lte('price', maxPrice);
    }

    if (dietary.isNotEmpty) {
      // dishes.dietary_flags is an array; "contains" ensures all provided flags exist.
      req = req.contains('dietary_flags', dietary);
    }

    // If your schema has cuisine, this will work; otherwise it will be ignored by the try/catch.
    if (cuisine != null && cuisine.isNotEmpty && cuisine.toLowerCase() != 'null') {
      try {
        req = req.ilike('cuisine', '%${_escapeLike(cuisine)}%');
      } catch (_) {
        // ignore: schema may not include cuisine yet
      }
    }

    final rows = await req.order('created_at', ascending: false).limit(80);
    final candidates = (rows as List).cast<Map<String, dynamic>>();
    final dishes = candidates.map(Dish.fromJson).toList();

    // AI rerank for best intent match and "NLP depth" feel.
    final rankedIds = await AIService.instance.rankDishIdsForQuery(
      query: query,
      candidateDishes: candidates,
      maxReturn: 30,
    );

    if (rankedIds.isEmpty) {
      return _SearchResult(
        query: query,
        aiFilters: parsed,
        results: dishes.take(30).toList(),
      );
    }

    final byId = {for (final d in dishes) d.id: d};
    final ranked = <Dish>[];
    for (final id in rankedIds) {
      final d = byId[id];
      if (d != null) ranked.add(d);
    }
    // Add any remaining (stable) so results don't feel missing.
    for (final d in dishes) {
      if (!ranked.any((x) => x.id == d.id)) ranked.add(d);
    }

    return _SearchResult(
      query: query,
      aiFilters: parsed,
      results: ranked.take(30).toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Theme.of(context).colorScheme.surface,
                    Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.70),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          tooltip: 'Back',
                          onPressed: () => Navigator.of(context).maybePop(),
                          icon: const Icon(Icons.arrow_back),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: TextField(
                            controller: _queryController,
                            focusNode: _queryFocus,
                            onSubmitted: _submit,
                            textInputAction: TextInputAction.search,
                            decoration: const InputDecoration(
                              hintText: 'Search dishes',
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Search',
                          onPressed: () => _submit(_queryController.text),
                          icon: const Icon(Icons.search),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 88),
            child: FutureBuilder<_SearchResult>(
              future: _future,
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text('Search failed: ${snap.error}'),
                    ),
                  );
                }
                final result = snap.data;
                if (result == null || result.results.isEmpty) {
                  return const Center(child: Text('No results'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                  itemCount: result.results.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final dish = result.results[index];
                    return _DishResultCard(dish: dish, query: result.query, filters: result.aiFilters);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _DishResultCard extends StatelessWidget {
  const _DishResultCard({required this.dish, required this.query, required this.filters});

  final Dish dish;
  final String query;
  final Map<String, dynamic> filters;

  @override
  Widget build(BuildContext context) {
    final flags = dish.dietaryFlags.take(4).toList();

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        showModalBottomSheet(
          context: context,
          showDragHandle: true,
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dish.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text('Rs ${dish.price}', style: Theme.of(context).textTheme.titleMedium),
                if ((dish.description ?? '').trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(dish.description!.trim()),
                ],
                if (flags.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final f in flags) Chip(label: Text(f)),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Matched for: "$query"',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.70),
                      ),
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.08),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.horizontal(left: Radius.circular(18)),
              child: SizedBox(
                width: 112,
                height: 112,
                child: dish.mediaUrl.trim().isEmpty
                    ? const ColoredBox(color: Color(0xFF111111))
                    : Image.network(
                        dish.mediaUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF111111)),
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
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text('Rs ${dish.price}', style: Theme.of(context).textTheme.bodyMedium),
                    if (flags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final f in flags)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                f,
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: Theme.of(context).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      _miniFilterHint(filters),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55),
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

class _SearchResult {
  const _SearchResult({required this.query, required this.aiFilters, required this.results});

  final String query;
  final Map<String, dynamic> aiFilters;
  final List<Dish> results;
}

String _miniFilterHint(Map<String, dynamic> filters) {
  final flags = _readStringList(filters['dietary_flags']);
  final maxPrice = _readNum(filters['max_price']);
  final cuisine = filters['cuisine']?.toString();

  final parts = <String>[];
  if (flags.isNotEmpty) parts.add(flags.join(', '));
  if (maxPrice != null) parts.add('≤ Rs $maxPrice');
  if (cuisine != null && cuisine.trim().isNotEmpty && cuisine.toLowerCase() != 'null') parts.add(cuisine.trim());
  if (parts.isEmpty) return 'AI search';
  return 'AI: ${parts.join(' · ')}';
}

List<String> _readStringList(dynamic v) {
  if (v is List) return v.map((e) => e.toString()).where((s) => s.trim().isNotEmpty).toList();
  return const [];
}

num? _readNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v.trim());
  return null;
}

List<String> _keywords(String query) {
  final normalized = query
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9\s-]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (normalized.isEmpty) return const [];

  const stop = {
    'i',
    'me',
    'my',
    'the',
    'a',
    'an',
    'and',
    'or',
    'to',
    'for',
    'with',
    'near',
    'in',
    'of',
    'under',
    'below',
    'less',
    'than',
    'rs',
    'pkr',
    'price',
    'cheap',
    'best',
  };

  final tokens = normalized.split(' ').where((t) => t.length >= 3 && !stop.contains(t)).toList();
  return tokens;
}

String _escapeLike(String s) => s.replaceAll('%', r'\%').replaceAll('_', r'\_');

