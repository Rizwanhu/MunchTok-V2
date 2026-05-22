import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Keeps `public.users` in sync with Supabase Auth (required for orders FK).
class UsersService {
  UsersService._();

  static final UsersService instance = UsersService._();

  SupabaseClient get _db => Supabase.instance.client;

  Future<void> ensureCurrentUserProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) return;

    final nameMeta = user.userMetadata?['name']?.toString().trim();
    final roleMeta = user.userMetadata?['role']?.toString().trim();
    final name = (nameMeta != null && nameMeta.isNotEmpty)
        ? nameMeta
        : (user.email?.split('@').first ?? 'User');
    final role = (roleMeta != null && roleMeta.isNotEmpty) ? roleMeta : 'customer';

    try {
      await _db.from('users').upsert(
        {
          'id': user.id,
          'name': name,
          'role': role,
        },
        onConflict: 'id',
      );
    } catch (e) {
      debugPrint('ensureCurrentUserProfile failed: $e');
      rethrow;
    }
  }
}
