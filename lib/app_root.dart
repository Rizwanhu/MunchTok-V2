import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/customer/customer_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/owner/owner_shell.dart';

import 'services/app_prefs.dart';
import 'services/owner_menu_service.dart';
import 'services/simulator_service.dart';
import 'services/users_service.dart';

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {

  bool _showingOnboarding = false;

  // ================= ONBOARDING =================

  void _maybeShowOnboarding() {

    if (_showingOnboarding) return;

    if (AppPrefs.hasSeenOnboarding) return;

    _showingOnboarding = true;

    WidgetsBinding.instance
        .addPostFrameCallback((_) async {

      if (!mounted) return;

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
          const OnboardingScreen(),
        ),
      );

      _showingOnboarding = false;

      if (mounted) {
        setState(() {});
      }
    });
  }

  // ================= UI =================

  @override
  Widget build(BuildContext context) {

    _maybeShowOnboarding();

    return StreamBuilder<AuthState>(

      stream:
      Supabase.instance.client.auth
          .onAuthStateChange,

      builder: (context, authSnap) {

        // ================= LOADING =================

        if (authSnap.connectionState ==
            ConnectionState.waiting) {

          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        final session =
            authSnap.data?.session;

        // ================= NOT LOGGED IN =================

        if (session == null) {

          AppPrefs.clearRole();

          return const LoginScreen();
        }

        UsersService.instance.ensureCurrentUserProfile();

        // ================= ROLE =================

        var role = AppPrefs.role;

        // If somehow role missing
        if (role == null) {
          // Try to recover role from Supabase user metadata.
          final user = Supabase.instance.client.auth.currentUser;
          final roleString = user?.userMetadata?['role']?.toString();
          role = AppRole.tryParse(roleString);

          if (role != null) {
            // Fire-and-forget: rebuild will route correctly on next frame.
            AppPrefs.setRole(role);
          } else {
            // If role is missing/invalid, force a clean state.
            WidgetsBinding.instance.addPostFrameCallback((_) {
              Supabase.instance.client.auth.signOut();
            });
            return const LoginScreen();
          }
        }

        // ================= ROUTING =================

        switch (role) {

          case AppRole.customer:

            SimulatorService.instance.stop();

            return const CustomerShell();

          case AppRole.owner:

            SimulatorService.instance.start();

            return FutureBuilder<String?>(
              future: OwnerMenuService.instance.ensureMyRestaurantExists(),
              builder: (context, snap) {
                if (snap.connectionState != ConnectionState.done) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                // Even if creation fails, still allow the shell to load.
                // Orders/Menu screens already show a helpful empty state.
                return const OwnerShell();
              },
            );
        }
      },
    );
  }
}