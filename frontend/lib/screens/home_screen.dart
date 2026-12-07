import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../util/format.dart';
import '../widgets/action_tile.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/mini_stat.dart';
import '../widgets/status_chip.dart';
import 'inventaris_screen.dart';
import 'pengumuman_screen.dart';
import 'ronda_screen.dart';

/// Beranda warga: sapaan, saldo kas, aksi cepat, ringkasan kas, pengumuman.
///
/// Angka dan pengumuman datang dari [Rt54Data] — Nhost saat ada sesi aktif,
/// data contoh saat belum ada. Grid aksi cepat tetap menu statis aplikasi,
/// tapi setiap tile sekarang punya tujuan nyata: pindah tab atau buka layar.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onPilihTab});

  /// Pindah tab di [AppShell] (0 Beranda, 1 Iuran, 2 Lapor, 3 Info, 4 Profil).
  final ValueChanged<int>? onPilihTab;

  /// Tujuan tiap tile [i] — tab atau layar. Satu tempat, tidak tersebar.
  void _jalankan(BuildContext context, int i) {
    switch (i) {
      case 0:
        onPilihTab?.call(2);
      case 1:
      case 3:
        onPilihTab?.call(1);
      case 2:
        onPilihTab?.call(3);
      case 4:
        Navigator.of(context)
            .push(MaterialPageRoute<void>(builder: (_) => const RondaScreen()));
      case 5:
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const InventarisScreen()),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final nama = Rt54Data.sapaanNama().trim();
    final rumah = Rt54Data.nomorRumah().trim();
    final identitas = [
      nama.isEmpty ? 'Warga' : nama,
      if (rumah.isNotEmpty) rumah,
    ].join(' · ');

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          greeting: 'Halo, selamat malam',
          name: identitas,
          child: AsyncBlock<RingkasanKas>(
            future: Rt54Data.ringkasan,
            builder: (context, kas) => SaldoCard(
              label: 'Saldo kas RT',
              value: rupiah(kas.saldo),
              trailingLabel: 'Iuran Nov',
              badge: const StatusChip(StatusKind.lunas, onDark: true),
            ),
          ),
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
              const _Caption('Aksi cepat'),
              GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: AppSpacing.gridGap,
                crossAxisSpacing: AppSpacing.gridGap,
                childAspectRatio: .86,
                children: [
                  for (var i = 0; i < _menuCepat.length; i++)
                    ActionTile(
                      icon: _menuCepat[i].$1,
                      title: _menuCepat[i].$2,
                      subtitle: _menuCepat[i].$3,
                      onTap: () => _jalankan(context, i),
                    ),
                ],
              ),

              const _Caption('Ringkasan kas'),
              AsyncBlock<RingkasanKas>(
                future: Rt54Data.ringkasan,
                builder: (context, kas) => Row(
                  children: [
                    Expanded(
                      child: MiniStat(
                        label: 'Masuk',
                        value: rupiah(kas.masuk, symbol: false),
                        valueColor: AppColors.ok,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MiniStat(
                        label: 'Keluar',
                        value: rupiah(kas.keluar, symbol: false),
                        valueColor: AppColors.bad,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MiniStat(
                        label: 'Saldo',
                        value: rupiah(kas.saldo, symbol: false),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Detail buku kas ada di tab Iuran & Kas.',
                style: AppText.bodyMuted,
              ),

              const _Caption('Pengumuman'),
              AsyncBlock<List<PengumumanRow>>(
                future: () => Rt54Data.pengumuman(batas: 3),
                builder: (context, pengumuman) => SectionCard(
                  title: 'Pengumuman terbaru',
                  action: 'Lihat semua',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const PengumumanScreen(),
                    ),
                  ),
                  children: [
                    if (pengumuman.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          'Belum ada pengumuman.',
                          style: AppText.bodyMuted,
                        ),
                      ),
                    for (final p in pengumuman)
                      AppListRow(
                        title: p.judul,
                        subtitle: p.waktu.isEmpty
                            ? p.preview
                            : '${p.preview} · ${p.waktu}',
                        trailing: StatusChip(statusKindOf(p.kategori)),
                        onTap: () => bukaPengumuman(context, p),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Menu aksi cepat — bagian tetap aplikasi, bukan data dari database.
/// Urutan menentukan tujuan di `HomeScreen._jalankan`.
const List<(IconData, String, String)> _menuCepat = [
  (Icons.campaign_outlined, 'Lapor Masalah', 'Lampu, got, sampah'),
  (Icons.payments_outlined, 'Iuran Saya', 'Lunas / belum'),
  (Icons.notifications_none, 'Pengumuman', 'Kabar RT'),
  (Icons.account_balance_wallet_outlined, 'Kas RT', 'Buku kas'),
  (Icons.nightlight_outlined, 'Jadwal Ronda', 'Minggu ini'),
  (Icons.handshake_outlined, 'Pinjam Barang', 'Tenda, kursi'),
];

class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.miniLabel),
    );
  }
}
