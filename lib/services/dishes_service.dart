import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/dish.dart';

class DishesService {
  DishesService._();

  static final DishesService instance = DishesService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<List<Dish>> fetchLatest({int limit = 50}) async {
    final rows = await _db
        .from('dishes')
        .select()
        .order('created_at', ascending: false)
        .limit(limit);
    return (rows as List).map((e) => Dish.fromJson(e)).toList();
  }

  Stream<List<Dish>> watchLatest({int limit = 50}) async* {
    // Initial load
    yield await fetchLatest(limit: limit);

    // Realtime changes: re-fetch on any insert/update/delete for simplicity (hackathon-friendly).
    final controller = StreamController<List<Dish>>();
    final channel = _db
        .channel('realtime:dishes')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'dishes',
          callback: (_) async {
            try {
              controller.add(await fetchLatest(limit: limit));
            } catch (_) {
              // ignore errors; UI can keep previous list
            }
          },
        )
        .subscribe();

    yield* controller.stream;

    await _db.removeChannel(channel);
    await controller.close();
  }
}

