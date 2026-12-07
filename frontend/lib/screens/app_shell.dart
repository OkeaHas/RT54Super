import 'package:flutter/material.dart';

import '../services/nhost_config.dart';
import '../widgets/rt54_bottom_nav.dart';
import 'aksi_peran.dart';
import 'home_screen.dart';
import 'info_screen.dart';
import 'iuran_screen.dart';
import 'lapor_screen.dart';
import 'profil_screen.dart';

/// Kerangka 5 tab warga: Beranda, Iuran, Lapor, Info, Profil.
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.onKeluar,
    this.aksiPeran,
    required this.mode,
  });

  /// Keluar dari sesi — diteruskan ke tab Profil.
  final VoidCallback onKeluar;

  /// Tombol peran opsional di tab Profil (lihat [AksiPeran]).
  final AksiPeran? aksiPeran;

  final AppMode mode;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      HomeScreen(onPilihTab: (i) => setState(() => _index = i)),
      const IuranScreen(),
      const LaporScreen(),
      const InfoScreen(),
      ProfilScreen(
        onKeluar: widget.onKeluar,
        aksiPeran: widget.aksiPeran,
        mode: widget.mode,
      ),
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: Rt54BottomNav(
        index: _index,
        onSelect: (i) => setState(() => _index = i),
        items: const [
          Rt54NavItem(
            label: 'Beranda',
            icon: Icons.home_outlined,
            activeIcon: Icons.home,
          ),
          Rt54NavItem(
            label: 'Iuran',
            icon: Icons.payments_outlined,
            activeIcon: Icons.payments,
          ),
          Rt54NavItem(
            label: 'Lapor',
            icon: Icons.campaign_outlined,
            activeIcon: Icons.campaign,
          ),
          Rt54NavItem(
            label: 'Info',
            icon: Icons.notifications_none,
            activeIcon: Icons.notifications,
          ),
          Rt54NavItem(
            label: 'Profil',
            icon: Icons.person_outline,
            activeIcon: Icons.person,
          ),
        ],
      ),
    );
  }
}
