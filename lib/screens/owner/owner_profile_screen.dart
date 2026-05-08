import 'package:flutter/material.dart';

import '../../services/app_prefs.dart';
import '../../services/auth_service.dart';

class OwnerProfileScreen extends StatefulWidget {
  const OwnerProfileScreen({super.key});

  @override
  State<OwnerProfileScreen> createState() => _OwnerProfileScreenState();
}

class _OwnerProfileScreenState extends State<OwnerProfileScreen> {
  final _auth = AuthService();
  late final _restaurantId =
      TextEditingController(text: AppPrefs.ownerRestaurantId ?? '');

  bool _busy = false;

  @override
  void dispose() {
    _restaurantId.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final id = _restaurantId.text.trim();
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Restaurant ID is required for owner demo')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await AppPrefs.setOwnerRestaurantId(id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Saved')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _logout() async {
    await _auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Owner')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Owner settings',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _restaurantId,
            decoration: const InputDecoration(
              labelText: 'Restaurant ID',
              border: OutlineInputBorder(),
              helperText: 'Paste the Supabase `restaurants.id` you own.',
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _logout,
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
            ),
          ),
        ],
      ),
    );
  }
}

