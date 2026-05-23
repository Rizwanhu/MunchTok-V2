/// Structured filters produced from natural language (LLM) before hitting Supabase.
class MenuSearchFilters {
  const MenuSearchFilters({
    required this.dietaryFlags,
    this.cuisine,
    this.cuisineKeywords = const [],
    this.textSearchTerms = const [],
    this.maxPrice,
    this.minPrice,
    this.popularity = PopularitySort.none,
    this.distanceMode = DistanceMode.none,
    this.maxKm,
  });

  final List<String> dietaryFlags;
  final String? cuisine;
  final List<String> cuisineKeywords;
  final List<String> textSearchTerms;
  final num? maxPrice;
  final num? minPrice;
  final PopularitySort popularity;
  final DistanceMode distanceMode;
  final double? maxKm;

  static const Set<String> canonicalDietary = {
    'vegetarian',
    'vegan',
    'spicy',
    'halal',
    'gluten-free',
    'dessert',
    'breakfast',
    'drinks',
  };

  factory MenuSearchFilters.fromAiJson(Map<String, dynamic> json) {
    final rawDietary = <String>[
      ..._readStringList(json['dietary_flags']),
      ..._readStringList(json['dietary']),
    ];

    final cuisine = _readNullableString(json['cuisine']);
    final cuisineKeywords = _readStringList(json['cuisine_keywords']);
    final textSearchTerms = _readStringList(json['text_search_terms']);

    return MenuSearchFilters(
      dietaryFlags: _normalizeDietary(rawDietary),
      cuisine: cuisine,
      cuisineKeywords: cuisineKeywords,
      textSearchTerms: textSearchTerms,
      maxPrice: _readNum(json['max_price']),
      minPrice: _readNum(json['min_price']),
      popularity: _readPopularity(json['sort_popularity']),
      distanceMode: _readDistanceMode(json['distance']),
      maxKm: _readDouble(
            json['distance'] is Map ? (json['distance'] as Map)['max_km'] : null,
          ) ??
          _readDouble(json['max_km']),
    );
  }

  /// Fallback when the model returns empty / invalid JSON.
  factory MenuSearchFilters.empty() => const MenuSearchFilters(dietaryFlags: []);

  MenuSearchFilters copyWith({
    List<String>? dietaryFlags,
    String? cuisine,
    List<String>? cuisineKeywords,
    List<String>? textSearchTerms,
    num? maxPrice,
    num? minPrice,
    PopularitySort? popularity,
    DistanceMode? distanceMode,
    double? maxKm,
  }) {
    return MenuSearchFilters(
      dietaryFlags: dietaryFlags ?? this.dietaryFlags,
      cuisine: cuisine ?? this.cuisine,
      cuisineKeywords: cuisineKeywords ?? this.cuisineKeywords,
      textSearchTerms: textSearchTerms ?? this.textSearchTerms,
      maxPrice: maxPrice ?? this.maxPrice,
      minPrice: minPrice ?? this.minPrice,
      popularity: popularity ?? this.popularity,
      distanceMode: distanceMode ?? this.distanceMode,
      maxKm: maxKm ?? this.maxKm,
    );
  }

  /// Light rules when the model returns an empty object (offline / parse failure).
  static MenuSearchFilters applyLocalHeuristics(MenuSearchFilters parsed, String query) {
    final lower = query.toLowerCase();
    var out = parsed;

    final flagSet = <String>{...parsed.dietaryFlags};
    void mergeFlags(Iterable<String> extra) {
      flagSet.addAll(_normalizeDietary(extra.toList()));
    }

    if (lower.contains('vegan')) {
      mergeFlags(const ['vegan']);
    } else if (RegExp(r'\bveg(etarian)?\b|\bveggie\b').hasMatch(lower)) {
      mergeFlags(const ['vegetarian']);
    }
    if (lower.contains('spicy') ||
        lower.contains('chili') ||
        lower.contains('chilli') ||
        RegExp(r'\bhot\b').hasMatch(lower)) {
      mergeFlags(const ['spicy']);
    }
    if (lower.contains('halal')) mergeFlags(const ['halal']);
    if (lower.contains('gluten') ||
        lower.contains('coeliac') ||
        lower.contains('celiac') ||
        RegExp(r'\bgf\b').hasMatch(lower)) {
      mergeFlags(const ['gluten-free']);
    }
    if (lower.contains('dessert') ||
        lower.contains('sweet') ||
        lower.contains('cake') ||
        lower.contains('ice cream')) {
      mergeFlags(const ['dessert']);
    }
    if (lower.contains('breakfast') || lower.contains('brunch')) {
      mergeFlags(const ['breakfast']);
    }
    if (RegExp(r'\bdrink(s)?\b|\bbeverage(s)?\b|\bjuice\b|\bsmoothie\b').hasMatch(lower)) {
      mergeFlags(const ['drinks']);
    }
    out = out.copyWith(dietaryFlags: flagSet.toList()..sort());

    var keywords = <String>{...out.cuisineKeywords};
    String? cuisine = out.cuisine;
    if (lower.contains('sushi') || lower.contains('maki') || lower.contains('sashimi')) {
      cuisine ??= 'Japanese';
      keywords.addAll(['sushi', 'maki', 'sashimi']);
    }
    out = out.copyWith(
      cuisine: cuisine,
      cuisineKeywords: keywords.toList(),
    );

    if (lower.contains('near me') || lower.contains('nearby') || lower.contains('close to me')) {
      out = out.copyWith(distanceMode: DistanceMode.nearMe, maxKm: out.maxKm ?? 25);
    }
    if (lower.contains('popular') || RegExp(r"\bwhat'?s\s+hot\b").hasMatch(lower)) {
      out = out.copyWith(popularity: PopularitySort.high);
    } else if (lower.contains('trending') || lower.contains('right now')) {
      out = out.copyWith(popularity: PopularitySort.trending);
    }
    final priceMatch = RegExp(r'(?:under|below|less than|<)\s*(\d{2,5})').firstMatch(lower);
    if (priceMatch != null && out.maxPrice == null) {
      out = out.copyWith(maxPrice: num.tryParse(priceMatch.group(1)!));
    }
    return out;
  }

  /// Map stored `dietary_flags` values to the same canonical set used in search.
  static List<String> normalizeDietaryTokens(List<String> raw) => _normalizeDietary(raw);

  bool get hasStructuredConstraint =>
      dietaryFlags.isNotEmpty ||
      maxPrice != null ||
      minPrice != null ||
      popularity != PopularitySort.none ||
      distanceMode != DistanceMode.none ||
      (cuisine != null && cuisine!.trim().isNotEmpty) ||
      cuisineKeywords.isNotEmpty ||
      textSearchTerms.isNotEmpty;
}

enum PopularitySort { none, trending, high }

enum DistanceMode { none, nearMe }

List<String> _normalizeDietary(List<String> raw) {
  final out = <String>{};
  for (final s in raw) {
    final t = s.toLowerCase().trim();
    if (t.isEmpty) continue;

    String syn;
    if (t == 'veg' || t == 'veggie' || t == 'vegetarian') {
      syn = 'vegetarian';
    } else if (t == 'vegan') {
      syn = 'vegan';
    } else if (t == 'spicy' || t == 'hot' || t == 'chili' || t == 'chilli') {
      syn = 'spicy';
    } else if (t == 'halal') {
      syn = 'halal';
    } else if (t == 'gluten-free' ||
        t == 'gluten free' ||
        t == 'glutenfree' ||
        t == 'gf' ||
        t == 'coeliac' ||
        t == 'celiac') {
      syn = 'gluten-free';
    } else if (t.contains('gluten') && t.contains('free')) {
      syn = 'gluten-free';
    } else if (t == 'dessert' || t == 'sweet' || t == 'sweets') {
      syn = 'dessert';
    } else if (t == 'breakfast' || t == 'brunch') {
      syn = 'breakfast';
    } else if (t == 'drinks' || t == 'drink' || t == 'beverage' || t == 'beverages') {
      syn = 'drinks';
    } else {
      syn = t.replaceAll('_', '-');
    }

    if (MenuSearchFilters.canonicalDietary.contains(syn)) {
      out.add(syn);
    }
  }
  return out.toList()..sort();
}

PopularitySort _readPopularity(dynamic v) {
  final s = v?.toString().toLowerCase().trim();
  if (s == null || s.isEmpty || s == 'null' || s == 'none') return PopularitySort.none;
  if (s.contains('trend') || s == 'new') return PopularitySort.trending;
  if (s.contains('popular') || s == 'high' || s.contains('hot')) return PopularitySort.high;
  return PopularitySort.none;
}

DistanceMode _readDistanceMode(dynamic v) {
  if (v is String) {
    final m = v.toLowerCase().trim();
    if (m.contains('near') || m == 'local') return DistanceMode.nearMe;
    return DistanceMode.none;
  }
  if (v is! Map) return DistanceMode.none;
  final mode = v['mode']?.toString().toLowerCase().trim();
  if (mode == null || mode.isEmpty) return DistanceMode.none;
  if (mode.contains('near') || mode == 'local') return DistanceMode.nearMe;
  return DistanceMode.none;
}

List<String> _readStringList(dynamic v) {
  if (v is List) {
    return v.map((e) => e.toString().trim()).where((s) => s.isNotEmpty).toList();
  }
  return const [];
}

num? _readNum(dynamic v) {
  if (v is num) return v;
  if (v is String) return num.tryParse(v.trim());
  return null;
}

double? _readDouble(dynamic v) {
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v.trim());
  return null;
}

String? _readNullableString(dynamic v) {
  if (v == null) return null;
  final s = v.toString().trim();
  if (s.isEmpty || s.toLowerCase() == 'null') return null;
  return s;
}
