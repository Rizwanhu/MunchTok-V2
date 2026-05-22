import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app_prefs.dart';
import 'users_service.dart';

class AuthService {

  final SupabaseClient _supabase =
      Supabase.instance.client;

  // ================= CURRENT USER =================

  User? get currentUser =>
      _supabase.auth.currentUser;

  // ================= AUTH STREAM =================

  Stream<AuthState> get authStateChanges =>
      _supabase.auth.onAuthStateChange;

  // ================= SIGN UP =================

  Future<AuthResponse> signUpWithEmail(
      String email,
      String password,
      String role,
      String name,
      ) async {

    try {

      final response =
      await _supabase.auth.signUp(

        email: email,
        password: password,

        data: {
          'role': role,
          'name': name,
        },
      );

      // SAVE ROLE LOCALLY
      final parsedRole =
      AppRole.tryParse(role);

      if (parsedRole != null) {
        await AppPrefs.setRole(parsedRole);
        if (parsedRole == AppRole.customer) {
          await AppPrefs.clearOwnerRestaurantId();
        }
      }

      if (response.user != null) {
        await UsersService.instance.ensureCurrentUserProfile();
      }

      return response;

    } catch (e) {

      debugPrint(
        'Error signing up with email: $e',
      );

      rethrow;
    }
  }

  // ================= LOGIN =================

  Future<AppRole> signInWithEmail(
      String email,
      String password,
      ) async {

    try {

      // LOGIN
      final response =
      await _supabase.auth
          .signInWithPassword(

        email: email,
        password: password,
      );

      final user =
          response.user;

      if (user == null) {
        throw Exception(
          'User not found.',
        );
      }

      // GET ROLE FROM USER METADATA
      final roleString =
      user.userMetadata?['role'];

      final role =
      AppRole.tryParse(roleString);

      if (role == null) {
        throw Exception(
          'Role not found.',
        );
      }

      // SAVE ROLE LOCALLY
      await AppPrefs.setRole(role);
      if (role == AppRole.customer) {
        await AppPrefs.clearOwnerRestaurantId();
      }

      await UsersService.instance.ensureCurrentUserProfile();

      return role;

    } catch (e) {

      debugPrint(
        'Error signing in with email: $e',
      );

      rethrow;
    }
  }

  // ================= GOOGLE LOGIN =================

  Future<void> signInWithGoogle() async {

    try {

      await _supabase.auth.signInWithOAuth(
        OAuthProvider.google,

        redirectTo:
        'io.supabase.coderush://login-callback/',
      );

    } catch (e) {

      debugPrint(
        'Error signing in with Google: $e',
      );

      rethrow;
    }
  }

  // ================= RESET PASSWORD =================

  Future<void> resetPassword(
      String email,
      ) async {

    try {

      await _supabase.auth
          .resetPasswordForEmail(email);

    } catch (e) {

      debugPrint(
        'Error resetting password: $e',
      );

      rethrow;
    }
  }

  // ================= LOGOUT =================

  Future<void> signOut() async {

    try {

      await _supabase.auth.signOut();

      await AppPrefs.clearRole();
      await AppPrefs.clearOwnerRestaurantId();

    } catch (e) {

      debugPrint(
        'Error signing out: $e',
      );

      rethrow;
    }
  }
}