import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'screens/customer/customer_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/owner/owner_shell.dart';

import 'services/app_prefs.dart';
import 'services/simulator_service.dart';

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

        // ================= ROLE =================

        final role = AppPrefs.role;

        // If somehow role missing
        if (role == null) {

          return const Scaffold(
            body: Center(
              child: Text(
                'Role not found.',
              ),
            ),
          );
        }

        // ================= ROUTING =================

        switch (role) {

          case AppRole.customer:

            SimulatorService.instance.stop();

            return const CustomerShell();

          case AppRole.owner:

            SimulatorService.instance.start();

            return const OwnerShell();
        }
      },
    );
  }
}