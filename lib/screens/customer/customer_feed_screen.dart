import 'package:flutter/material.dart';

/// Minimal feed screen to keep customer navigation working.
///
/// The original vertical-video feed implementation was commented out; this
/// screen provides a stable entry point for the Customer flow and can be
/// expanded later.
class CustomerFeedScreen extends StatelessWidget {
  const CustomerFeedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Feed')),
      body: const Center(
        child: Text('Customer Feed'),
      ),
    );
  }
}
