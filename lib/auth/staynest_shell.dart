import 'package:flutter/material.dart';

import '../hotel_map_page.dart';
import '../hotels_page.dart';
import 'profile_page.dart';
import 'reservations_page.dart';

class StayNestShell extends StatefulWidget {
  const StayNestShell({super.key});

  @override
  State<StayNestShell> createState() => _StayNestShellState();
}

class _StayNestShellState extends State<StayNestShell> {
  int _selectedIndex = 0;

  static const _pages = <Widget>[
    HotelsPage(),
    HotelMapPage(),
    ReservationsPage(),
    ProfilePage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.hotel_outlined),
            selectedIcon: Icon(Icons.hotel),
            label: 'Hotels',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(Icons.bookmark_border),
            selectedIcon: Icon(Icons.bookmark),
            label: 'Bookings',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
