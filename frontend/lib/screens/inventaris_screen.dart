import 'package:flutter/material.dart';

import '../models/data_rows.dart';
import '../models/status_kind.dart';
import '../services/app_session.dart' as sesi;
import '../services/data_gateway.dart';
import '../theme/app_tokens.dart';
import '../widgets/app_card.dart';
import '../widgets/async_block.dart';
import '../widgets/gradient_header.dart';
import '../widgets/status_chip.dart';

/// **Inventaris & Peminjaman** — barang milik RT dan siapa sedang meminjamnya.
///
/// Warga mengajukan pinjam (tanggal mulai–selesai) lalu menunggu keputusan
/// pengurus; pengurus melihat semua permintaan dan menyetujui/menolak.
class InventarisScreen extends StatefulWidget {
  const InventarisScreen({super.key});

  @override
  State<InventarisScreen> createState() => _InventarisScreenState();
}

class _InventarisScreenState extends State<InventarisScreen> {
  int _versi = 0;

  bool get _pengurus => sesi.AppSession.now.isPengurus;

  Future<List<PinjamRow>> _daftarPermintaan() =>
      _pengurus ? Rt54Data.peminjamanSemua() : Rt54Data.peminjamanSaya();

  Future<void> _ajukan(BarangRow b) async {
    final hariIni = DateTime.now();
    final rentang = await showDateRangePicker(
      context: context,
      firstDate: DateTime(hariIni.year, hariIni.month, hariIni.day),
      lastDate: hariIni.add(const Duration(days: 180)),
      helpText: 'Pilih tanggal pinjam',
      saveText: 'Ajukan',
      initialDateRange: DateTimeRange(
        start: DateTime(hariIni.year, hariIni.month, hariIni.day),
        end: DateTime(hariIni.year, hariIni.month, hariIni.day)
            .add(const Duration(days: 1)),
      ),
    );
    if (rentang == null) return;

    try {
      await Rt54Data.ajukanPinjam(
        inventarisId: b.id,
        mulai: rentang.start,
        selesai: rentang.end,
      );
      if (!mounted) return;
      setState(() => _versi++);
      _pesan('Permintaan ${b.nama} terkirim — menunggu persetujuan pengurus.');
    } catch (e) {
      if (!mounted) return;
      _pesan(pesanRamah(e));
    }
  }

  Future<void> _putuskan(PinjamRow p, String status) async {
    try {
      await Rt54Data.ubahStatusPinjam(id: p.id, status: status);
      if (!mounted) return;
      setState(() => _versi++);
      _pesan('${p.barang}: ${status.toUpperCase()}.');
    } catch (e) {
      if (!mounted) return;
      _pesan(pesanRamah(e));
    }
  }

  void _pesan(String teks) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(teks)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            pengurus: _pengurus,
            greeting: 'Inventaris RT',
            name: 'BARANG BERSAMA',
            child: AsyncBlock<List<BarangRow>>(
              future: Rt54Data.inventaris,
              builder: (context, list) {
                final siap = list.where((b) => b.tersedia).length;
                return SaldoCard(
                  label: 'Siap dipinjam',
                  value: '$siap barang',
                  trailingLabel: 'Jenis',
                  trailingValue: '${list.length}',
                );
              },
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
                KeyedSubtree(
                  key: ValueKey('barang-$_versi'),
                  child: AsyncBlock<List<BarangRow>>(
                    future: Rt54Data.inventaris,
                    builder: (context, list) {
                      if (list.isEmpty) {
                        return const EmptyNote(
                          'Belum ada barang inventaris yang dicatat.',
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _Caption('Barang RT'),
                          for (final b in list) _kartuBarang(b),
                        ],
                      );
                    },
                  ),
                ),
                const _Caption('Permintaan pinjam'),
                KeyedSubtree(
                  key: ValueKey('pinjam-$_versi'),
                  child: AsyncBlock<List<PinjamRow>>(
                    future: _daftarPermintaan,
                    builder: (context, list) {
                      if (list.isEmpty) {
                        return EmptyNote(
                          _pengurus
                              ? 'Belum ada permintaan pinjam.'
                              : 'Kamu belum pernah mengajukan pinjam barang.',
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final p in list) _kartuPermintaan(p),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _kartuBarang(BarangRow b) {
    return SectionCard(
      title: b.nama,
      badge: StatusChip(statusKindOf(b.status)),
      children: [
        AppListRow(
          title: 'Jumlah',
          trailing: Text(
            '${b.jumlah} unit',
            style: AppText.rowTitle.copyWith(fontFeatures: kTabularFigures),
          ),
        ),
        const SizedBox(height: 6),
        if (b.tersedia)
          FilledButton.tonal(
            onPressed: () => _ajukan(b),
            child: const Text('Ajukan pinjam'),
          )
        else
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Sedang dipinjam warga lain. Coba lagi setelah dikembalikan.',
              style: AppText.rowSubtitle,
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _kartuPermintaan(PinjamRow p) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(p.barang, style: AppText.rowTitle)),
              const SizedBox(width: 8),
              StatusChip(statusKindOf(p.status)),
            ],
          ),
          if (p.pemohon.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(p.pemohon, style: AppText.rowSubtitle),
          ],
          if ((p.mulai ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '${p.mulai} → ${p.selesai ?? '—'}',
              style: AppText.miniLabel,
            ),
          ],
          if (_pengurus && p.menunggu) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _putuskan(p, 'disetujui'),
                    child: const Text('Setujui'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                    ),
                    onPressed: () => _putuskan(p, 'ditolak'),
                    child: const Text('Tolak'),
                  ),
                ),
              ],
            ),
          ],
          if (_pengurus && p.status == 'disetujui') ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => _putuskan(p, 'selesai'),
              child: const Text('Tandai sudah dikembalikan'),
            ),
          ],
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
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Text(text.toUpperCase(), style: AppText.miniLabel),
    );
  }
}