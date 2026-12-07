import 'package:flutter/material.dart';

import '../models/status_kind.dart';
import '../theme/app_tokens.dart';
import '../util/format.dart';
import '../widgets/action_tile.dart';
import '../widgets/app_card.dart';
import '../widgets/gradient_header.dart';
import '../widgets/mini_stat.dart';
import '../widgets/rt54_bottom_nav.dart';
import '../widgets/status_chip.dart';

/// Papan contoh tema — pasangan Flutter dari `sketches/004-hibrida/index.html`.
///
/// Gunanya satu: memastikan token di `lib/theme/` benar-benar menghasilkan
/// tampilan yang disetujui di sketch. Hapus begitu layar asli sudah lengkap.
class ThemePreviewScreen extends StatefulWidget {
  const ThemePreviewScreen({super.key});

  @override
  State<ThemePreviewScreen> createState() => _ThemePreviewScreenState();
}

class _ThemePreviewScreenState extends State<ThemePreviewScreen> {
  int _navIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            greeting: 'Halo, selamat malam',
            name: 'Budi Santoso · No. 12',
            child: SaldoCard(
              label: 'Saldo kas RT',
              value: rupiah(4250000),
              trailingLabel: 'Iuran Nov',
              badge: const StatusChip(StatusKind.lunas, onDark: true),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.screen, 0, AppSpacing.screen, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const _Caption('Bahasa status — satu tabel, dipakai semua modul'),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final kind in StatusKind.values) StatusChip(kind)],
                ),

                const _Caption('Kartu & baris data'),
                SectionCard(
                  title: 'Laporan saya',
                  action: 'Lihat semua',
                  onAction: () {},
                  children: const [
                    AppListRow(
                      title: 'Lampu jalan mati',
                      subtitle: '#L-102 · 3 hari lalu',
                      trailing: StatusChip(StatusKind.diproses),
                    ),
                    AppListRow(
                      title: 'Sampah menumpuk',
                      subtitle: '#L-098 · 1 minggu lalu',
                      trailing: StatusChip(StatusKind.selesai),
                    ),
                  ],
                ),

                const _Caption('Buku kas — angka tabular'),
                Row(
                  children: [
                    Expanded(
                      child: MiniStat(
                        label: 'Masuk',
                        value: rupiah(1850000, symbol: false),
                        valueColor: AppColors.ok,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MiniStat(
                        label: 'Keluar',
                        value: rupiah(-620000, symbol: false),
                        valueColor: AppColors.bad,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MiniStat(label: 'Saldo', value: rupiah(4250000, symbol: false)),
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${rupiah(4250000)} · ${rupiahShort(4250000)} · ${rupiahShort(-150000)}',
                    style: AppText.bodyMuted,
                  ),
                ),

                const _Caption('Grid aksi'),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: AppSpacing.gridGap,
                  crossAxisSpacing: AppSpacing.gridGap,
                  childAspectRatio: 1.55,
                  children: const [
                    ActionTile(
                      icon: Icons.campaign_outlined,
                      title: 'Lapor Masalah',
                      subtitle: 'Lampu, got, sampah',
                    ),
                    ActionTile(
                      icon: Icons.payments_outlined,
                      title: 'Iuran Saya',
                      subtitle: 'Lunas / belum',
                    ),
                    ActionTile(
                      icon: Icons.notifications_none,
                      title: 'Pengumuman',
                      subtitle: '3 belum dibaca',
                    ),
                    ActionTile(
                      icon: Icons.nightlight_outlined,
                      title: 'Jadwal Ronda',
                      subtitle: 'Minggu ini',
                    ),
                  ],
                ),

                const _Caption('Tombol'),
                FilledButton(onPressed: () {}, child: const Text('Kirim laporan')),
                const SizedBox(height: 10),
                OutlinedButton(onPressed: () {}, child: const Text('Ubah profil')),
                const SizedBox(height: 10),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                  onPressed: () {},
                  child: const Text('Keluar'),
                ),

                const _Caption('Form'),
                const _FieldLabel('Kategori'),
                TextField(
                  readOnly: true,
                  decoration: const InputDecoration(
                    hintText: 'Lampu jalan mati',
                    suffixIcon: Icon(Icons.expand_more),
                  ),
                ),
                const _FieldLabel('Deskripsi'),
                TextField(
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Tulis keterangan singkat'),
                ),
                const _FieldLabel('Jumlah (Rp)'),
                TextField(
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 13, fontFeatures: kTabularFigures),
                  decoration: const InputDecoration(hintText: '50000'),
                ),

                const _Caption('Header mode pengurus'),
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  child: GradientHeader(
                    pengurus: true,
                    greeting: 'Mode Pengurus · Bendahara',
                    name: 'Kelola Iuran & Kas',
                    child: SaldoCard(
                      label: 'Terkumpul Nov',
                      value: rupiah(1850000),
                      trailingLabel: 'Kepatuhan',
                      trailingValue: '37/52 KK',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: Rt54BottomNav(
        index: _navIndex,
        onSelect: (i) => setState(() => _navIndex = i),
        items: const [
          Rt54NavItem(label: 'Beranda', icon: Icons.home_outlined, activeIcon: Icons.home),
          Rt54NavItem(label: 'Iuran', icon: Icons.payments_outlined, activeIcon: Icons.payments),
          Rt54NavItem(label: 'Lapor', icon: Icons.campaign_outlined, activeIcon: Icons.campaign),
          Rt54NavItem(label: 'Info', icon: Icons.notifications_none, activeIcon: Icons.notifications),
          Rt54NavItem(label: 'Profil', icon: Icons.person_outline, activeIcon: Icons.person),
        ],
      ),
    );
  }
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.miniLabel),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 4),
      child: Text(text.toUpperCase(), style: AppText.fieldLabel),
    );
  }
}
