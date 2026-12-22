import 'package:flutter/material.dart';

import '../../models/data_rows.dart';
import '../../services/data_gateway.dart';
import '../../services/nhost_config.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_block.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/rt54_bottom_nav.dart';
import '../aksi_peran.dart';
import '../inventaris_screen.dart';
import '../ronda_screen.dart';
import 'buat_pengumuman_screen.dart';
import 'data_rumah_screen.dart';
import 'kelola_iuran_screen.dart';
import 'kelola_laporan_screen.dart';
import 'pengurus_home_screen.dart';

/// Kerangka mode pengurus — header navy, 4 tab kerja + tab Akun.
class PengurusShell extends StatefulWidget {
  const PengurusShell({
    super.key,
    required this.onKeluar,
    this.aksiLihatWarga,
    required this.mode,
  });

  /// Keluar dari sesi — diteruskan ke tab Akun.
  final VoidCallback onKeluar;

  /// "Lihat sebagai warga" (pengurus Nhost) — `null` bila tidak berlaku.
  final AksiPeran? aksiLihatWarga;

  final AppMode mode;

  @override
  State<PengurusShell> createState() => _PengurusShellState();
}

class _PengurusShellState extends State<PengurusShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final screens = [
      PengurusHomeScreen(onPilihTab: (i) => setState(() => _index = i)),
      const KelolaIuranScreen(),
      const KelolaLaporanScreen(),
      const BuatPengumumanScreen(),
      _AkunPengurusScreen(
        onKeluar: widget.onKeluar,
        aksiLihatWarga: widget.aksiLihatWarga,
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
            icon: Icons.dashboard_outlined,
            activeIcon: Icons.dashboard,
          ),
          Rt54NavItem(
            label: 'Iuran',
            icon: Icons.payments_outlined,
            activeIcon: Icons.payments,
          ),
          Rt54NavItem(
            label: 'Laporan',
            icon: Icons.fact_check_outlined,
            activeIcon: Icons.fact_check,
          ),
          Rt54NavItem(
            label: 'Umum',
            icon: Icons.campaign_outlined,
            activeIcon: Icons.campaign,
          ),
          Rt54NavItem(
            label: 'Akun',
            icon: Icons.person_outline,
            activeIcon: Icons.person,
          ),
        ],
      ),
    );
  }
}

/// Tab Akun pengurus: identitas, kepemilikan peran, aksi sesi.
class _AkunPengurusScreen extends StatefulWidget {
  const _AkunPengurusScreen({
    required this.onKeluar,
    this.aksiLihatWarga,
    required this.mode,
  });

  final VoidCallback onKeluar;
  final AksiPeran? aksiLihatWarga;
  final AppMode mode;

  @override
  State<_AkunPengurusScreen> createState() => _AkunPengurusScreenState();
}

class _AkunPengurusScreenState extends State<_AkunPengurusScreen> {
  @override
  Widget build(BuildContext context) {
    final nama = Rt54Data.sapaanNama().trim();
    final rumah = Rt54Data.nomorRumah().trim();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          pengurus: true,
          greeting: 'Akun',
          name: [
            nama.isEmpty ? 'Pengurus' : nama,
            if (rumah.isNotEmpty) rumah,
          ].join(' · ').toUpperCase(),
          child: SaldoCard(label: 'Peran', value: 'Pengurus RT'),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            28,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              AsyncBlock<ProfilRow>(
                future: Rt54Data.profil,
                builder: (context, profil) => SectionCard(
                  title: 'Data akun',
                  children: [
                    AppListRow(
                      title: 'Nama',
                      trailing: Text(profil.nama, style: AppText.rowTitle),
                    ),
                    AppListRow(
                      title: 'Nomor rumah',
                      trailing: Text(
                        profil.nomorRumah,
                        style: AppText.rowTitle,
                      ),
                    ),
                    AppListRow(
                      title: 'Kontak',
                      trailing: Text(
                        profil.kontak ?? '—',
                        style: AppText.rowTitle,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),
              const AppCard(
                child: Text(
                  'Hak pengurus (mencatat iuran, mengubah status laporan, '
                  'membuat pengumuman) ditentukan oleh izin Hasura di server, '
                  'bukan oleh tampilan di aplikasi.',
                  style: AppText.bodyMuted,
                ),
              ),
              const SizedBox(height: 12),

              OutlinedButton.icon(
                icon: const Icon(Icons.home_work_outlined, size: 18),
                label: const Text('Data rumah & kode undangan'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const DataRumahScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.nightlight_outlined, size: 18),
                label: const Text('Jadwal ronda & kehadiran'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RondaScreen()),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Inventaris & permintaan pinjam'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const InventarisScreen(),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              if (widget.aksiLihatWarga != null) ...[
                OutlinedButton(
                  onPressed: widget.aksiLihatWarga!.aksi,
                  child: Text(widget.aksiLihatWarga!.label),
                ),
                const SizedBox(height: 10),
              ],
              if (widget.mode.isNhost)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.danger,
                  ),
                  onPressed: widget.onKeluar,
                  child: const Text('Keluar'),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
