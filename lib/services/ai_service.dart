import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class AIService {
  AIService._();
  static final AIService instance = AIService._();

  final String _apiKey = dotenv.env['GEMINI_API_KEY'] ?? '';
  // Ensure your base URL points to v1beta or v1
  final String _apiBase = dotenv.env['GEMINI_API_BASE'] ?? 'https://generativelanguage.googleapis.com/v1beta';
  late final List<String> _models = _parseModels(dotenv.env['GEMINI_MODELS']);

  static List<String> _parseModels(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      // Default fallbacks: use stable, broadly available model IDs.
      // In 2026, many "-latest" aliases can 404; prefer stable short names.
      return const [
        'models/gemini-2.5-flash',
        'models/gemini-2.5-pro',
        'models/gemini-2.0-flash',
        'models/gemini-1.5-flash',
      ];
    }

    final seen = <String>{};
    final out = <String>[];
    for (final part in raw.split(',')) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      final normalized = _normalizeModelName(trimmed);
      if (seen.add(normalized)) out.add(normalized);
    }
    return out;
  }

  static String _normalizeModelName(String input) {
    var s = input.trim();
    if (s.isEmpty) return s;

    // Accept both "gemini-2.5-pro" and "models/gemini-2.5-pro".
    if (!s.startsWith('models/')) {
      s = 'models/$s';
    }

    // Avoid accidental endpoint suffixes in env.
    s = s.replaceAll(':generateContent', '').replaceAll(':generate', '');
    return s;
  }

  /// Generate text using Gemini/fallback models.
  /// Tries each configured model in order. If a model call fails, it moves to the next.
  /// Throws if all models fail.
  Future<String> generateText(String prompt, {int maxTokens = 512}) async {
    if (_apiKey.isEmpty) {
      throw StateError('GEMINI_API_KEY is not set. Please set it in your .env file.');
    }

    Exception? lastException;

    for (final model in _models) {
      try {
        final resp = await _callModelWithRetries(model, prompt, maxTokens: maxTokens);
        if (resp != null && resp.isNotEmpty) return resp;
      } catch (e, st) {
        lastException = e is Exception ? e : Exception(e.toString());
        if (kDebugMode) {
          // ignore: avoid_print
          print('Model $model failed: $e\n$st');
        }
        // continue to next model
      }
    }

    throw lastException ?? Exception('All models failed without returning a message.');
  }

  Future<Map<String, dynamic>> parseMenuSearch(String query) async {
    final prompt = '''
You extract structured restaurant-menu search filters from the user's natural-language request.

User request: "$query"

Return ONLY valid JSON (no markdown). Use this shape and keys exactly:
{
  "dietary_flags": ["vegetarian"|"vegan"|"spicy"|"halal"|"gluten-free"|"dessert"|"breakfast"|"drinks", ...],
  "cuisine": "high-level cuisine label or null (e.g. Japanese, Italian)",
  "cuisine_keywords": ["sushi", "ramen", ...],
  "text_search_terms": ["extra tokens to match in dish name/description, or empty"],
  "max_price": <number or null>,
  "min_price": <number or null>,
  "sort_popularity": "none" | "trending" | "high",
  "distance": { "mode": "none" | "near_me", "max_km": <number or null> }
}

Rules:
- Map "hot", "chili" -> include "spicy" in dietary_flags when they mean spice heat.
- Map "gluten free", "celiac", "GF" -> "gluten-free".
- "veg" / vegetarian requests -> "vegetarian".
- "dessert", "sweet", "cake" -> "dessert". "breakfast", "brunch" -> "breakfast". "drinks", "beverage" -> "drinks".
- Budget phrases like "under 500", "below 300", "less than 200" -> max_price (use the same currency unit as in the text; numbers only).
- "popular", "trending", "right now", "what's hot" -> sort_popularity "high" or "trending" (trending if they emphasize new/now).
- "near me", "nearby", "close" -> distance.mode "near_me" (max_km null means app default ~25km).
- For dish-type intent without a bare keyword (e.g. sushi, biryani, pasta), put the dish tokens in cuisine_keywords (not just substring guessing later).
- If the query is purely exploratory, still set sort_popularity/distance when implied.

Examples:
- "Something spicy and vegetarian under 500" -> dietary_flags ["spicy","vegetarian"], max_price 500
- "What's popular near me right now" -> sort_popularity "high", distance {"mode":"near_me","max_km":null}
- "I want sushi but I'm gluten-free" -> dietary_flags ["gluten-free"], cuisine "Japanese", cuisine_keywords ["sushi","maki","sashimi"]
- "Dessert near me" -> dietary_flags ["dessert"], distance {"mode":"near_me","max_km":null}
''';

    try {
      final response = await _generateWithJsonMimeType(prompt, maxTokens: 768);
      final cleanJson = response.replaceAll('```json', '').replaceAll('```', '').trim();
      final decoded = jsonDecode(cleanJson);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (e) {
      debugPrint('parseMenuSearch JSON-mime failed: $e');
      try {
        final response = await generateText(prompt, maxTokens: 768);
        final cleanJson = response.replaceAll('```json', '').replaceAll('```', '').trim();
        final decoded = jsonDecode(cleanJson);
        if (decoded is Map<String, dynamic>) return decoded;
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (e2) {
        debugPrint('parseMenuSearch fallback failed: $e2');
      }
    }
    return {};
  }

  Future<String> _generateWithJsonMimeType(String prompt, {int maxTokens = 512}) async {
    if (_apiKey.isEmpty) {
      throw StateError('GEMINI_API_KEY is not set. Please set it in your .env file.');
    }
    Exception? lastException;
    for (final model in _models) {
      try {
        final resp = await _callModelWithRetries(
          model,
          prompt,
          maxTokens: maxTokens,
          extraGenerationConfig: {'responseMimeType': 'application/json'},
        );
        if (resp != null && resp.isNotEmpty) return resp;
      } catch (e, st) {
        lastException = e is Exception ? e : Exception(e.toString());
        if (kDebugMode) {
          print('Model $model JSON parse call failed: $e\n$st');
        }
      }
    }
    throw lastException ?? Exception('All models failed for JSON generation.');
  }

  /// Reranks candidate dishes for an NL query.
  /// Returns an ordered list of dish IDs (best match first).
  ///
  /// Designed to feel "deep" while staying hackathon-friendly:
  /// - The DB does fast narrowing (keywords + filters)
  /// - The LLM does semantic intent alignment + rerank
  Future<List<String>> rankDishIdsForQuery({
    required String query,
    required List<Map<String, dynamic>> candidateDishes,
    double? userLat,
    double? userLng,
    int maxReturn = 30,
  }) async {
    if (candidateDishes.isEmpty) return const [];

    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final locHint = (userLat != null && userLng != null)
        ? 'Customer approximate location for "near me" context: lat $userLat, lng $userLng. Prefer dishes whose restaurant is plausibly closer when the query cares about distance.\n'
        : '';

    // Keep prompt size bounded (avoid token blow-ups).
    final limited = candidateDishes.take(50).map((d) {
      final rest = d['restaurants'];
      final restaurantName = rest is Map ? rest['name']?.toString() : null;
      final km = d['_distance_km'];
      return {
        'id': d['id']?.toString(),
        'name': d['name'],
        'description': d['description'],
        'price': d['price'],
        'cuisine': d['cuisine'],
        'dietary_flags': d['dietary_flags'],
        'restaurant_name': restaurantName,
        if (km is num) 'distance_km': km,
      };
    }).toList();

    final prompt = '''
You are an expert food search ranking engine.
User query: "$trimmed"
$locHint
Given these dishes (JSON array), rerank them by best semantic match to the query.
Consider:
- HARD constraints: dietary flags, gluten-free, spice level, explicit budget in the query
- cuisine and dish-type intent (e.g. sushi, biryani) even if the word is only in description
- popularity / "right now" wording (prefer items that sound broadly appealing when asked)
- distance when the user asked for "near me" and distance_km is present (lower is better)

Return ONLY a valid JSON array of dish IDs (strings), best first.
Do not include markdown. Do not include any other keys.
Max return: $maxReturn

DISHES_JSON:
${jsonEncode(limited)}
''';

    final response = await generateText(prompt, maxTokens: 512);
    try {
      final clean = response.replaceAll('```json', '').replaceAll('```', '').trim();
      final decoded = jsonDecode(clean);
      if (decoded is List) {
        return decoded
            .map((e) => e.toString().trim())
            .where((s) => s.isNotEmpty)
            .take(maxReturn)
            .toList();
      }
    } catch (e) {
      debugPrint('Failed to parse rerank JSON: $e');
    }
    return const [];
  }

  Future<String?> _callModelWithRetries(
    String model,
    String prompt, {
    int maxTokens = 512,
    int retries = 2,
    Map<String, dynamic>? extraGenerationConfig,
  }) async {
    int attempt = 0;
    while (attempt <= retries) {
      try {
        return await _callModel(
          model,
          prompt,
          maxTokens: maxTokens,
          extraGenerationConfig: extraGenerationConfig,
        );
      } catch (e) {
        attempt += 1;
        if (attempt > retries) rethrow;
        final backoff = Duration(milliseconds: 300 * (1 << (attempt - 1)));
        await Future.delayed(backoff);
      }
    }
    return null;
  }

  Future<String?> _callModel(
    String model,
    String prompt, {
    int maxTokens = 512,
    Map<String, dynamic>? extraGenerationConfig,
  }) async {
    // 1. FIXED ENDPOINT: Gemini uses :generateContent, not :generate
    final uri = Uri.parse('$_apiBase/$model:generateContent');

    final headers = {
      'Content-Type': 'application/json; charset=utf-8',
    };

    final generationConfig = <String, dynamic>{
      'maxOutputTokens': maxTokens,
      if (extraGenerationConfig != null) ...extraGenerationConfig,
    };

    // 2. FIXED PAYLOAD: Gemini requires the contents array structure
    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': prompt}
          ]
        }
      ],
      'generationConfig': generationConfig,
    });

    final uriWithKey = uri.replace(queryParameters: {...uri.queryParameters, if (_apiKey.isNotEmpty) 'key': _apiKey});

    final response = await http.post(uriWithKey, headers: headers, body: body).timeout(const Duration(seconds: 30));

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final Map<String, dynamic> json = jsonDecode(response.body);

      // 3. FIXED PARSING: Extracting text from the nested Gemini response structure
      try {
        if (json.containsKey('candidates') && json['candidates'] is List && json['candidates'].isNotEmpty) {
          final candidate = json['candidates'][0];
          if (candidate.containsKey('content') && candidate['content']['parts'] is List) {
            final parts = candidate['content']['parts'];
            if (parts.isNotEmpty && parts[0].containsKey('text')) {
              return parts[0]['text'].toString().trim();
            }
          }
        }
      } catch (e) {
        if (kDebugMode) {
          print('Error parsing Gemini response: $e');
        }
      }

      // If parsing fails but the request was successful, return the raw body for debugging
      return response.body.trim();
    }

    // Non-successful status
    throw HttpException('Model call failed (${response.statusCode}): ${response.body}');
  }
}

class HttpException implements Exception {
  final String message;
  HttpException(this.message);
  @override
  String toString() => 'HttpException: $message';
}