import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Upload image to Supabase Storage and return URL
  Future<String?> uploadImage(String bucket, String path, File imageFile) async {
    try {
      await _supabase.storage.from(bucket).upload(path, imageFile);
      return _supabase.storage.from(bucket).getPublicUrl(path);
    } catch (e) {
      debugPrint('Error uploading image: $e');
      return null;
    }
  }

  // Update user role or FCM token in our public.users table
  Future<void> updateUser(String userId, {String? role, String? name, String? fcmToken}) async {
    try {
      final updates = {
        if (role != null) 'role': role,
        if (name != null) 'name': name,
        if (fcmToken != null) 'fcm_token': fcmToken,
      };

      if (updates.isNotEmpty) {
        await _supabase.from('users').update(updates).eq('id', userId);
      }
    } catch (e) {
      debugPrint('Error updating user: $e');
      rethrow;
    }
  }

  // Get user data
  Future<Map<String, dynamic>?> getUser(String userId) async {
    try {
      final data = await _supabase
          .from('users')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return data;
    } catch (e) {
      debugPrint('Error getting user: $e');
      return null;
    }
  }
}
