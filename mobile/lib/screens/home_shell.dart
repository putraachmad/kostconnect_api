import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../auth_provider.dart';
import 'admin_screens.dart';
import 'dashboard_screen.dart';
import 'kamar_screens.dart';
import 'riwayat_notifikasi_screens.dart';

/// Kerangka navigasi bawah; menu berbeda untuk Admin dan User.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _i = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.watch<AuthProvider>().isAdmin;

    final pages = isAdmin
        ? const <Widget>[DashboardScreen(), KelolaKamarScreen(), PesananMasukScreen(), RiwayatScreen(), NotifikasiScreen()]
        : const <Widget>[DashboardScreen(), KamarListScreen(), RiwayatScreen(), NotifikasiScreen()];

    const home = NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda');
    const riwayat = NavigationDestination(icon: Icon(Icons.history), label: 'Riwayat');
    const notif = NavigationDestination(icon: Icon(Icons.notifications_outlined), selectedIcon: Icon(Icons.notifications), label: 'Notifikasi');
    final dests = isAdmin
        ? const <NavigationDestination>[
            home,
            NavigationDestination(icon: Icon(Icons.meeting_room_outlined), selectedIcon: Icon(Icons.meeting_room), label: 'Kamar'),
            NavigationDestination(icon: Icon(Icons.inbox_outlined), selectedIcon: Icon(Icons.inbox), label: 'Pesanan'),
            riwayat,
            notif,
          ]
        : const <NavigationDestination>[
            home,
            NavigationDestination(icon: Icon(Icons.search), label: 'Cari Kamar'),
            riwayat,
            notif,
          ];

    return Scaffold(
      body: pages[_i],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: dests,
      ),
    );
  }
}
