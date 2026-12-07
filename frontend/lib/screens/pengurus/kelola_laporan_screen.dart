import 'package:flutter/material.dart';

import '../../models/data_rows.dart';
import '../../models/status_kind.dart';
import '../../services/data_gateway.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/async_block.dart';
import '../../widgets/gradient_header.dart';
import '../../widgets/status_chip.dart';

/// Kelola Laporan: ubah status Dilaporkan → Diproses → Selesai + catatan.
///
/// Daftar dan aksi ubah status membaca/menulis lewat [Rt54Data] — Nhost saat
/// ada sesi aktif, data contoh saat belum ada.
class KelolaLaporanScreen extends StatefulWidget {
  const KelolaLaporanScreen({super.key});

  @override
  State<KelolaLaporanScreen> createState() => _KelolaLaporanScreenState();
}

class _KelolaLaporanScreenState extends State<KelolaLaporanScreen> {
  /// Dinaikkan setelah ubah status sukses supaya daftar dimuat ulang.
  int _versi = 0;

  Future<void> _ubahStatus(
    LaporanRow laporan,
    String status, {
    String? catatan,
  }) async {
    try {
      await Rt54Data.ubahStatusLaporan(
        id: laporan.id,
        status: status.toLowerCase(),
        catatan: catatan,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            catatan == null || catatan.trim().isEmpty
                ? 'Status jadi ${status.toUpperCase()}.'
                : 'Status & catatan tersimpan.',
          ),
        ),
      );
      setState(() => _versi++);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Gagal mengubah status: $e')));
    }
  }

  void _bukaSheet(LaporanRow laporan) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SheetTindakLanjut(
        laporan: laporan,
        onSimpan: (status, catatan) =>
            _ubahStatus(laporan, status, catatan: catatan),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(
          pengurus: true,
          greeting: 'Sekretaris · Tindak lanjut',
          name: 'Ubah status laporan',
          child: KeyedSubtree(
            key: ValueKey('header-$_versi'),
            child: AsyncBlock<List<LaporanRow>>(
              future: Rt54Data.laporanSemua,
              builder: (context, daftar) => SaldoCard(
                label: 'Belum selesai',
                value:
                    '${daftar.where((l) => l.status != 'selesai').length} laporan',
                trailingLabel: 'Total',
                trailingValue: '${daftar.length} laporan',
              ),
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
              const _Caption('Semua laporan'),
              KeyedSubtree(
                key: ValueKey('daftar-$_versi'),
                child: AsyncBlock<List<LaporanRow>>(
                  future: Rt54Data.laporanSemua,
                  builder: (context, daftar) {
                    if (daftar.isEmpty) {
                      return const EmptyNote('Belum ada laporan masuk.');
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final l in daftar)
                          AppCard(
                            onTap: () => _bukaSheet(l),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        l.judul,
                                        style: AppText.rowTitle,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    StatusChip(statusKindOf(l.status)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${l.pelapor} · ${l.kode}',
                                  style: AppText.rowSubtitle,
                                ),
                                const SizedBox(height: 4),
                                Text(l.waktu, style: AppText.miniLabel),
                                if ((l.catatanPengurus ?? '')
                                    .trim()
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    'Catatan: ${l.catatanPengurus}',
                                    style: AppText.rowSubtitle,
                                  ),
                                ],
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () => _bukaSheet(l),
                                        child: const Text('Ubah status'),
                                      ),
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
              ),

              const _Caption('Catatan tindak lanjut'),
              AppCard(
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 18,
                      color: AppColors.muted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Catatan disimpan per laporan — buka kartu laporan di atas, '
                        'pilih status, lalu tulis catatan untuk warga.',
                        style: AppText.rowSubtitle,
                      ),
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

/// Lembar tindak lanjut: pilih status + tulis catatan, satu simpan.
class _SheetTindakLanjut extends StatefulWidget {
  const _SheetTindakLanjut({required this.laporan, required this.onSimpan});

  final LaporanRow laporan;
  final void Function(String status, String? catatan) onSimpan;

  @override
  State<_SheetTindakLanjut> createState() => _SheetTindakLanjutState();
}

class _SheetTindakLanjutState extends State<_SheetTindakLanjut> {
  static const _pilihan = ['DILAPORKAN', 'DIPROSES', 'SELESAI'];

  late String _status = widget.laporan.status.toUpperCase();
  late final TextEditingController _catatan = TextEditingController(
    text: widget.laporan.catatanPengurus ?? '',
  );
  bool _mengirim = false;

  @override
  void dispose() {
    _catatan.dispose();
    super.dispose();
  }

  void _simpan() {
    final teks = _catatan.text.trim();
    setState(() => _mengirim = true);
    widget.onSimpan(_status, teks.isEmpty ? null : teks);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.of(context).viewInsets.bottom;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 12 + inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tindak lanjut laporan', style: AppText.sectionTitle),
            const SizedBox(height: 4),
            Text(
              '${widget.laporan.judul} · ${widget.laporan.kode}',
              style: AppText.bodyMuted,
            ),
            const SizedBox(height: 12),
            Text('STATUS', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              children: [
                for (final s in _pilihan)
                  ChoiceChip(
                    label: Text(s),
                    selected: _status == s,
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text('CATATAN UNTUK WARGA', style: AppText.fieldLabel),
            const SizedBox(height: 6),
            TextField(
              controller: _catatan,
              maxLines: 3,
              enabled: !_mengirim,
              decoration: const InputDecoration(
                hintText: 'Contoh: lampu sudah diganti, tunggu pengiriman',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _mengirim ? null : _simpan,
              child: const Text('Simpan catatan'),
            ),
          ],
        ),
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
