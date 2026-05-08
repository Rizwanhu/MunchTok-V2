import 'package:flutter/material.dart';

import 'cart_screen.dart';
import 'customer_feed_screen.dart';
import 'customer_orders_screen.dart';
import '../profile_screen.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
<<<<<<< HEAD
      const CustomerFeedScreen(),
=======
      CustomerFeedScreen(
        onOpenCartTab: () => setState(() => _index = 1),
      ),
>>>>>>> 57da9019346db17ca050fc6a9faa6e451c9cd80d
      const CartScreen(),
      const CustomerOrdersScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.play_arrow), label: 'Feed'),
          NavigationDestination(icon: Icon(Icons.shopping_cart), label: 'Cart'),
          NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Orders'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

