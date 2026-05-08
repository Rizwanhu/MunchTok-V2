import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DatabaseService {
  final SupabaseClient _supabase = Supabase.instance.client;

  // Upload image to Supabase Storage and return URL
  Future<String?> uploadProfileImage(String userId, File imageFile) async {
    try {
      final fileName = '$userId-${DateTime.now().millisecondsSinceEpoch}.jpg';
      final path = 'avatars/$fileName';

      // Upload to 'avatars' bucket
      await _supabase.storage.from('avatars').upload(path, imageFile);

      // Get public URL
      final imageUrl = _supabase.storage.from('avatars').getPublicUrl(path);
      return imageUrl;
    } catch (e) {
      debugPrint('Error uploading profile image: $e');
      return null;
    }
  }

  // Save profile data to Supabase
  Future<void> saveProfile(String userId, {String? name, String? email, String? imageUrl}) async {
    try {
      final updates = {
        'id': userId,
        if (name != null) 'name': name,
        if (email != null) 'email': email,
        if (imageUrl != null) 'image_url': imageUrl,
        'updated_at': DateTime.now().toIso8601String(),
      };

      await _supabase.from('profiles').upsert(updates);
    } catch (e) {
      debugPrint('Error saving profile: $e');
      rethrow;
    }
  }

  // Get profile data
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final data = await _supabase
          .from('profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      return data;
    } catch (e) {
      debugPrint('Error getting profile: $e');
      return null;
    }
  }
}
