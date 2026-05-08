import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/app_role.dart';
import 'screens/customer/customer_shell.dart';
import 'screens/login_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/owner/owner_shell.dart';
import 'screens/role_select_screen.dart';
import 'services/app_prefs.dart';
import 'services/simulator_service.dart';

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _showingOnboarding = false;
  bool _showingRoleSelect = false;

  void _maybeShowOnboarding() {
    if (_showingOnboarding) return;
    if (AppPrefs.hasSeenOnboarding) return;

    _showingOnboarding = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
      _showingOnboarding = false;
      if (mounted) setState(() {});
    });
  }

  void _maybeShowRoleSelect() {
    if (_showingRoleSelect) return;
    if (AppPrefs.role != null) return;

    _showingRoleSelect = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const RoleSelectScreen()),
      );
      _showingRoleSelect = false;
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    _maybeShowOnboarding();

    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, authSnap) {
        final session = authSnap.data?.session;

        if (authSnap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (session == null) {
          return const LoginScreen();
        }

        final role = AppPrefs.role;
        if (role == null) {
          _maybeShowRoleSelect();
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        switch (role) {
          case AppRole.customer:
            SimulatorService.instance.stop(); // Stop simulator if switching to customer
            return const CustomerShell();
          case AppRole.owner:
            SimulatorService.instance.start(); // Start 1Hz simulator for owner
            return const OwnerShell();
        }
      },
    );
  }
}

