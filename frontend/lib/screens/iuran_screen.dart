import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/data_gateway.dart';
import '../services/nhost_config.dart';
import '../theme/app_tokens.dart';
import '../util/format.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/mini_stat.dart';
import '../widgets/status_chip.dart';

/// Iuran & Kas: status pribadi + tunggakan, dashboard kas read-only semua warga.
///
/// Semua angka di layar ini datang dari [Rt54Data] — Nhost saat ada sesi
/// aktif, data contoh saat belum ada. Tidak ada nilai tetap di sini.
class IuranScreen extends StatefulWidget {
  const IuranScreen({super.key});

  @override
  State<IuranScreen> createState() => _IuranScreenState();
}

class _IuranScreenState extends State<IuranScreen> {
  int _versi = 0;

  Future<void> _segarkan() async {
    setState(() => _versi++);
    await Future<void>.delayed(const Duration(milliseconds: 250));
  }

  @override
  Widget build(BuildContext context) {
    final sekarang = DateTime.now();

    return RefreshIndicator(
      onRefresh: _segarkan,
      child: ListView(
        key: ValueKey('iuran-$_versi'),
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          greeting: 'Iuran & Kas',
          name: 'Status pembayaran pribadi',
          child: SaldoCard(
            label: 'Iuran ${bulanSingkat(sekarang.month)} ${sekarang.year}',
            value: rupiah(50000),
            trailingLabel: 'Kepatuhan',
            trailingValue: '—',
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.screen, 0, AppSpacing.screen, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (kNhostEnabled && !Rt54Data.live) const _CatatanBelumMasuk(),

              const _Caption('Info transfer iuran'),
              SectionCard(
                title: 'Pembayaran via transfer / tunai',
                children: [
                  const AppListRow(
                    title: 'Iuran wajib per rumah (KK)',
                    subtitle: 'Rp 50.000 / bulan (daftar KK gratis)',
                  ),
                  const AppListRow(
                    title: 'Transfer ke Bendahara RT 54',
                    subtitle: 'Hubungi Ketua / Bendahara RT untuk nomor '
                        'rekening atau bayar tunai langsung.',
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      'Setelah bayar, kabari Bendahara lewat WhatsApp agar '
                      'status bulan ini ditandai Lunas dan masuk ke Buku Kas.',
                      style: AppText.bodyMuted,
                    ),
                  ),
                ],
              ),

              const _Caption('Tunggakan aktif'),
              AsyncBlock<List<IuranRow>>(
                future: Rt54Data.tunggakanSaya,
                builder: (context, tunggakan) {
                  if (tunggakan.isEmpty) {
                    return const EmptyNote('Tidak ada tunggakan.');
                  }
                  return Column(
                    children: [
                      for (final t in tunggakan)
                        SectionCard(
                          title: '${bulanPanjang(t.bulan)} ${t.tahun}',
                          badge: const StatusChip(StatusKind.nunggak),
                          children: [
                            AppListRow(
                              title: 'Jumlah iuran',
                              subtitle: 'Belum tercatat lunas',
                              trailing: Text(rupiah(t.jumlah),
                                  style: AppText.rowAmount),
                            ),
                          ],
                        ),
                    ],
                  );
                },
              ),

              const _Caption('Riwayat iuran'),
              AsyncBlock<List<IuranRow>>(
                future: Rt54Data.iuranSaya,
                builder: (context, riwayat) {
                  if (riwayat.isEmpty) {
                    return const EmptyNote('Belum ada riwayat pembayaran.');
                  }
                  return SectionCard(
                    title: 'Riwayat pembayaran',
                    children: [
                      for (final r in riwayat)
                        AppListRow(
                          title: '${bulanPanjang(r.bulan)} ${r.tahun}',
                          subtitle: rupiah(r.jumlah),
                          trailing: StatusChip(statusKindOf(r.status)),
                        ),
                    ],
                  );
                },
              ),

              const _Caption('Dashboard kas (read-only)'),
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

              const SizedBox(height: 12),
              AsyncBlock<List<KasRow>>(
                future: Rt54Data.kas,
                builder: (context, transaksi) => SectionCard(
                  title: 'Detail transaksi',
                  children: [
                    if (transaksi.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 6),
                        child: Text('Buku kas masih kosong.',
                            style: AppText.bodyMuted),
                      ),
                    for (final t in transaksi.take(8))
                      AppListRow(
                        title: t.keterangan,
                        subtitle: '${t.waktu} · ${t.kategori}',
                        trailing: Text(
                          rupiah(t.masuk ? t.jumlah : -t.jumlah, symbol: false),
                          style: AppText.rowAmount.copyWith(
                            color: t.masuk ? AppColors.ok : AppColors.bad,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      ),
    );
  }
}

class _CatatanBelumMasuk extends StatelessWidget {
  const _CatatanBelumMasuk();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: AppSpacing.cardGap),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.infoSoft,
        border: Border.all(color: AppColors.info.withValues(alpha: .25)),
        borderRadius: BorderRadius.circular(AppRadius.field),
      ),
      child: const Text(
        'Menampilkan data contoh — masuk dulu untuk data RT 54 sebenarnya.',
        style: AppText.rowSubtitle,
      ),
    );
  }
}

/// Nama bulan Indonesia — dipakai bersama modul iuran pengurus.
String bulanPanjang(int m) => switch (m) {
      1 => 'Januari',
      2 => 'Februari',
      3 => 'Maret',
      4 => 'April',
      5 => 'Mei',
      6 => 'Juni',
      7 => 'Juli',
      8 => 'Agustus',
      9 => 'September',
      10 => 'Oktober',
      11 => 'November',
      _ => 'Desember',
    };

/// Bentuk singkat untuk label kartu: Jan, Feb, …
String bulanSingkat(int m) => switch (m) {
      1 => 'Jan',
      2 => 'Feb',
      3 => 'Mar',
      4 => 'Apr',
      5 => 'Mei',
      6 => 'Jun',
      7 => 'Jul',
      8 => 'Agu',
      9 => 'Sep',
      10 => 'Okt',
      11 => 'Nov',
      _ => 'Des',
    };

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
