import 'package:flutter/material.dart';

import '../../models/data_rows.dart';
import '../../models/status_kind.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_block.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/mini_stat.dart';
import '../../widgets/status_chip.dart';
import 'data_rumah_screen.dart';

/// Data yang dibutuhkan beranda pengurus, dikumpulkan sekali dalam satu
/// pemuatan supaya seluruh angka di layar berasal dari sumber yang sama.
typedef _Beranda = ({
  RingkasanKas kas,
  List<KkRow> kk,
  List<LaporanRow> laporan,
});

Future<_Beranda> _muatBeranda() async {
  final kas = await Rt54Data.ringkasan();
  final kk = await Rt54Data.daftarKk();
  final laporan = await Rt54Data.laporanSemua();
  return (kas: kas, kk: kk, laporan: laporan);
}

/// Beranda mode pengurus — header navy, fokus kerja bendahara/sekretaris.
class PengurusHomeScreen extends StatefulWidget {
  const PengurusHomeScreen({super.key, this.onPilihTab});

  final ValueChanged<int>? onPilihTab;

  @override
  State<PengurusHomeScreen> createState() => _PengurusHomeScreenState();
}

class _PengurusHomeScreenState extends State<PengurusHomeScreen> {
  int _versi = 0;

  Future<void> _segarkan() async {
    setState(() => _versi++);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _segarkan,
      child: AsyncBlock<_Beranda>(
        key: ValueKey('pengurus-home-$_versi'),
        future: _muatBeranda,
        builder: (context, data) {
          final kas = data.kas;
          final nunggak = data.kk.where((k) => k.status != 'lunas').length;
          final lunas = data.kk.where((k) => k.status == 'lunas').length;
          final laporanBaru =
              data.laporan.where((l) => l.status == 'dilaporkan').length;

          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
          children: [
            GradientHeader(
              pengurus: true,
              greeting: 'Mode Pengurus · Bendahara',
              name: 'Kelola Iuran & Kas',
              child: SaldoCard(
                label: 'Terkumpul Nov',
                value: rupiah(1850000),
                trailingLabel: 'Kepatuhan',
                trailingValue: '$lunas/${data.kk.length} KK',
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screen, 0, AppSpacing.screen, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _Caption('Perlu tindakan'),
                  Row(
                    children: [
                      Expanded(
                        child: MiniStat(
                          label: 'Belum bayar',
                          value: '$nunggak KK',
                          valueColor: AppColors.warn,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MiniStat(
                          label: 'Laporan baru',
                          value: '$laporanBaru',
                          valueColor: AppColors.info,
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                          child:
                              MiniStat(label: 'Ronda pekan ini', value: '8 KK')),
                    ],
                  ),

                  const _Caption('Aksi pengurus'),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: AppSpacing.gridGap,
                    crossAxisSpacing: AppSpacing.gridGap,
                    childAspectRatio: 1.55,
                    children: [
                      ActionTile(
                        icon: Icons.payments_outlined,
                        title: 'Catat pembayaran',
                        subtitle: 'Per KK per bulan',
                        onTap: () => widget.onPilihTab?.call(1),
                      ),
                      ActionTile(
                        icon: Icons.fact_check_outlined,
                        title: 'Ubah status laporan',
                        subtitle: 'Diproses / selesai',
                        onTap: () => widget.onPilihTab?.call(2),
                      ),
                      ActionTile(
                        icon: Icons.campaign_outlined,
                        title: 'Buat pengumuman',
                        subtitle: 'Penting / umum',
                        onTap: () => widget.onPilihTab?.call(3),
                      ),
                      ActionTile(
                        icon: Icons.people_outline,
                        title: 'Data warga',
                        subtitle: 'Kelola KK',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DataRumahScreen(),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const _Caption('Buku kas'),
                  Row(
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
                            value: rupiah(kas.saldo, symbol: false)),
                      ),
                    ],
                  ),

                  const _Caption('Laporan masuk terbaru'),
                  SectionCard(
                    title: 'Menunggu tindakan',
                    action: 'Semua',
                    onAction: () => widget.onPilihTab?.call(2),
                    children: [
                      for (final l in data.laporan.take(2))
                        AppListRow(
                          title: l.judul,
                          subtitle: '${l.pelapor} · ${l.kode}',
                          trailing: StatusChip(statusKindOf(l.status)),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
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
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.miniLabel),
    );
  }
}
